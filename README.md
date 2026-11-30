# LiquidGlass

`com.axs.liquidglass` — 从 `liquidify_assets`（Liquidify 1.4.9 的资产提取包）重构出的液态玻璃插件工程。
Metal 着色器与玻璃参数配方按原样保留，Objective-C 侧按本仓库命名与分层约定重写。

## 目录

```
LiquidGlass/
├── AxsLiquidGlass.plist              # 注入过滤器（SpringBoard / PosterBoard / UIKit）
├── AxsLiquidGlassBuild.mk            # 与面板共用的 SDK / 部署版本
├── Makefile                          # tweak + 面板 aggregate
├── Headers/AxsLiquidGlassPrivate.h   # 从二进制资产确认的 hook 目标类
├── Hooks/
│   ├── AxsLiquidGlassMain.xm             # 配置预载、着色器预热
│   ├── AxsLiquidGlassSystemUI.xm         # 材质、文件夹、资源库、通知、菜单、灵动岛、音量 HUD
│   ├── AxsLiquidGlassControlCenter.xm    # 控制中心容器与滑块
│   └── AxsLiquidGlassKeyboard.xm         # 键盘、滑条、开关、底栏
├── Sources/
│   ├── AxsLiquidGlassConfig.{h,m}        # 偏好快照与功能开关
│   ├── AxsLiquidGlassPreferences.h       # 单一配置文件的读写与通知
│   ├── AxsLiquidGlassPaths.h             # 资源与偏好路径（rootful/rootless/roothide）
│   ├── AxsLiquidGlassMetal.{h,m}         # 着色器源码合成、编译与管线缓存
│   ├── AxsLiquidGlassRecipeStore.{h,m}   # 玻璃配方 JSON 读取
│   ├── AxsLiquidGlassMaterial.{h,m}      # 配方 + 偏好 → 着色器 uniform
│   ├── AxsLiquidGlassScene.{h,m}         # 窗口背景快照 → MTLTexture（按窗口共享）
│   ├── AxsLiquidGlassRenderer.{h,m}      # CAMetalLayer + CADisplayLink 绘制玻璃
│   ├── AxsLiquidGlassView.{h,m}          # 玻璃表面（Metal + 模糊兜底 + 渐变柔光）
│   └── AxsLiquidGlassEffects.{h,m}       # 统一挂载入口、去重、视图分类
├── AxsLiquidGlassPrefs/              # PreferenceBundle（面板）
└── layout/
    ├── Library/LiquidGlass/Metal/    # 13 个 Metal 着色器 + 1 个本插件顶点适配器
    ├── Library/LiquidGlass/Recipes/  # 16 个玻璃配方 JSON
    └── Library/PreferenceLoader/Preferences/AxsLiquidGlassPrefs.plist
```

## 渲染流程

1. `AxsLiquidGlassScene` 在需要时用 `drawViewHierarchyInRect:` 抓取窗口背景，抓取期间隐藏所有玻璃表面，避免自反馈；同一窗口内按 0.3 秒节流共享一张 `BGRA8_sRGB` 纹理。
2. 每个 `AxsLiquidGlassView` 用 `AxsLiquidGlassRenderer`（`CAMetalLayer` + `CADisplayLink`）绘制一个四边形，采样共享背景纹理。
3. 顶点适配器 `AxsLiquidGlass.vertex.metal` 只做本插件的坐标映射（视图矩形 → 窗口归一化采样坐标），片元仍是原生入口 `lg_portable_background`。
4. `AxsLiquidGlassMaterial` 把配方里的 `input*` 参数映射为 `LGNativeBG`（272 字节，字段偏移由 `_Static_assert` 固定），用户滑条只缩放折射量、模糊与边缘宽度。
5. 首个 Metal 帧提交前，玻璃表面显示 `UIVisualEffectView` 模糊兜底；Metal 不可用或着色器编译失败时保持兜底。

着色器按模块合成后编译，模块顺序是硬性契约（后一个文件调用前一个文件的 helper）：

| 模块 | 顺序 |
|---|---|
| `glass` | NativeOptics → NativeDisplacement → NativeHighlightCore → NativeOpticsNoBleed → NativeGlass27 → NativeForeground27 → TabVertex → NativeForeground27Adapter → AxsLiquidGlass.vertex |
| `blur` | NativeBlur |
| `controlCenter` | NativeOptics → NativeDisplacement → NativeHighlightCore → CCHighlight27 → CCRenderBox27 |
| `renderBox` | NativeOptics → NativeRenderBoxBackground27 |
| `lockScreen` | GlassBackground17 |

运行期只编译 `glass`（SpringBoard 启动时异步预热，其他进程首次挂载时按需编译）。其余模块随包分发，供后续流程接入。

资产里的两个字体（`ADTNumeric.ttc`、`iOS26Clock-Bold.ttf`）没有随包分发：它们只服务于未移植的液态时钟，且属于系统字体副本。

## Hook 与功能的对应

| 参考 hook | 本工程处理 |
|---|---|
| `MTMaterialView didMoveToWindow`、`UIVisualEffectView didMoveToWindow` | 统一分类器判定 Dock / 文件夹 / 小组件 / 通知中心 / 控制中心 / 上下文菜单后挂载 |
| `SBFolderBackgroundView`、`SBHLibraryCategoryPodBackgroundView` | 文件夹、资源库 |
| `NCNotificationShortLookView(Controller)` | 通知中心 |
| `_UIContextMenuListView didAddSubview:` | 上下文菜单 |
| `CSQuickActionsButton`、`SBPasscodeNumberPadButton` | 锁屏快捷按钮、锁屏密码 |
| `SBCoverSheetPanelBackgroundContainerView`、`SBCoverSheetPresentationManager` | 锁屏封面（独立玻璃参数）+ 快照失效 |
| `SBSystemApertureContainerView/ViewController` | 灵动岛（含五色柔光、字体颜色） |
| `MRUWaveformView` | 音量 HUD |
| `SBElasticSliderMaterialWrapperView`、`CCUISteppedSliderView`、`_UISlider*FluidVisualElement`、`UISlider` | 滑条 |
| `CCUIContentModuleContentContainerView`、`CCUIModuleCollectionViewController`、`CCUIModularControlCenterOverlayViewController` | 控制中心 |
| `UIKB*BackdropView`、`UIInputSetHostView`、`UIKBRenderConfig`、`UIKeyboardCandidateViewStyle` | 键盘（含强制暗色、隐藏候选栏箭头底） |
| `UISwitch` | 开关 |
| `UITabBar` | 液态底栏 |

未移植（资产只有接口信息，没有函数体，无法保证行为）：HT* 主屏 27 动画、LSGlassClock 液态时钟、隐藏灵动岛、外部插件联动、自定义背景图与字体（两个字体也未打包）。这些在 README.md 里逐条说明。

- `HT*` 主屏幕 27 动画（类为内部动画对象，非 hook 点）
- `LSGlassClock` 液态时钟（PosterBoard 时钟渲染，需完整重写）
- 隐藏灵动岛、外部插件联动（TrollOpen/BarGesture/Kayoko）、自定义背景图片与字体
- `RBLayer/RBShape`、`CALayer addAnimation:`、`SBFolderIconZoomAnimator`、`CHUISWidgetScene` 等只影响渲染细节的 hook

## 构建

```sh
sh build.sh rootless          # 默认
sh build.sh rootless roothide # 分别编译
sh build.sh all
```

工程结构可用 skill 的 `scripts/doctor.py <工程目录>` 做只读检查。

产物在 `packages/`。安装后会向 `/Library/LiquidGlass/` 安装着色器与配方；偏好写入
`/var/mobile/Library/Preferences/com.axs.liquidglass.plist`，面板是唯一写入方。

## 已知限制

- 背景是「节流快照」而不是实时 backdrop 流，快速滚动时折射会滞后约 0.3 秒；这是公开 API 能拿到的上限。
- 每个玻璃表面占一个 `CAMetalLayer`，进程内最多 16 个，超出后自动退化为模糊。
- 注入 `com.apple.UIKit` 才能在第三方 App 内为键盘、滑条、开关上玻璃；设置 App 内部已跳过，避免影响正在编辑的面板。
- 尚未编译与真机验证。`scripts/doctor.py` 仅剩两条 `UIColorPickerViewControllerDelegate` 方法名的告警，属于协议要求的选择器。
