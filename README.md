# 格间 像素徽章工坊

格间是一个离线 HarmonyOS 像素画编辑器，对应《移动应用开发基础》主题二「可视化创意编辑与作品管理系统」。可以从空白画布绘制徽章，也可以打开森林或狼首徽章示例练习。

- 16×16 画布、12 色调色板、连线画笔、橡皮擦和区域填色
- 左右镜像画笔、整笔撤销与重做
- 实时缩略预览和浅色、深色背景预览
- 作品命名、保存、删除和冷启动恢复

## 开发环境与运行

- DevEco Studio 5.0.13.240
- HarmonyOS 5.0.5 SDK（API 17），ArkTS / ArkUI
- 已安装 HarmonyOS API 17 的本地手机模拟器或兼容真机

用 DevEco Studio 打开本目录并等待工程同步。启动手机模拟器，在设备列表选中该模拟器，然后运行 `entry`。真机调试时在 DevEco Studio 配置自己的调试签名。也可以用 DevEco Studio 自带的 Hvigor 执行 `assembleHap` 构建。

进入作品库后选择「新建作品」或「打开示例」。在画布上修改图案，点「保存作品」。退出应用进程并重新打开，选择刚才的作品即可继续编辑。

点击作品库顶部的「狼首示例」可打开可编辑的狼首徽章。用于课件的[透明底展示图](docs/wolf-badge.png)与应用内示例使用同一套像素。

## 代码与验证

- [软件需求说明书](docs/requirements.md)
- `entry/src/main/ets/editor/PixelEditor.ets` 实现坐标校验、画线、镜像、填色与历史记录。
- `entry/src/main/ets/components` 提供编辑页和可复用画布组件。
- `entry/src/main/ets/store/BadgeRepository.ets` 负责读写和校验作品数据。

用 Node.js 24 运行编辑逻辑测试。测试直接加载与应用工程共用的 ArkTS 源文件。

```text
node --test tests/pixel-editor.test.mjs
```

## 运行演示

[从空白画布画一颗像素草莓（47 秒，60 fps）](docs/strawberry-demo.mp4)

在 HarmonyOS 模拟器中新建作品，开启镜像勾画轮廓，填色后添加叶片、果籽和高光。演示还包括撤销与重做、切换预览背景、命名保存，以及从作品库重新打开画作。视频中的触点和步骤提示为后期标注。

## 模拟器运行截图

| 作品库 | 编辑 | 预览 |
| --- | --- | --- |
| <img src="docs/screenshots/wolf-recovered.png" alt="冷启动恢复的作品库" width="190"> | <img src="docs/screenshots/wolf-editor.png" alt="带有像素画布和调色板的编辑界面" width="190"> | <img src="docs/screenshots/wolf-preview.png" alt="不显示网格线的徽章预览" width="190"> |

查看[测试记录](docs/test-results.md)可复现镜像绘制、区域填色和重启恢复验证。

[查看狼首示例与冷启动恢复录屏](docs/demo.mp4)。录屏演示打开狼首示例、镜像点绘、整笔撤销、保存作品，以及停止进程重启后重新打开作品。
