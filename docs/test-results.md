# 格间测试记录

验证环境为 DevEco Studio 5.0.13.240、HarmonyOS 5.0.5（API 17）和 Huawei_Phone 本地模拟器。Hvigor 成功构建 HAP，HAP 已在模拟器运行。编辑模块的 6 项 Node.js 测试全部通过。

| 类型 | 输入或前置条件 | 预期结果 | 实际结果 |
| --- | --- | --- | --- |
| 正常 | 在示例徽章内点选与当前颜色不同的填色 | 触点所在同色连通区域变色，外部保持原色 | 通过。比对了填色前后触点与外部的像素。[填色截图](screenshots/fill-check.png) |
| 正常 | Mock 画笔从第 3 列拖到第 9 列，中间无触摸采样 | 像素连续，整笔可撤销与重做 | 通过。测试逐格核对线段和撤销结果。 |
| 边界 | Mock 在第 16 行第 1 列开启镜像绘制 | 同行第 16 列同步绘制，擦除与撤销作用于两侧 | 通过。实际模拟器也验证了镜像拖绘与[整笔撤销](screenshots/undo-check.png)。 |
| 边界 | Mock 将上一行最右列与下一行最左列设为相同色，其余格子不同色 | 油漆桶不会跨行连通两格 | 通过。断言仅触点格变色。 |
| 异常 | Mock 输入坐标 -1、16、0.5 或颜色编号 99 | 返回 false，画布和历史不变 | 通过。断言像素快照仍为空且无法撤销。 |
| 集成 | 保存森林徽章，停止应用进程后重新启动，再打开作品 | 作品库出现该作品；恢复修改过的像素；可继续画下一笔 | 通过。[重启后的作品库](screenshots/library.png)、[恢复后的画布](screenshots/editor.png)、[在恢复的作品上继续绘制](screenshots/resume-check.png)。 |

自动测试命令为 `node --test tests/pixel-editor.test.mjs`。

## 狼首徽章复测

在 HarmonyOS API 17 本地模拟器打开「狼首示例」，开启镜像，在透明区域点绘一格。截图中的原格和对称格均写入画笔色，撤销后二者恢复。在保存后结束应用进程，重启并从作品库打开，再逐格比对画布中心采样。256 格与保存前一致。

[镜像后](screenshots/wolf-mirror-check.png) · [撤销后](screenshots/wolf-undo-check.png) · [重启后](screenshots/wolf-reopened.png) · [运行录屏](demo.mp4)
