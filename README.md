# 机器人购物模拟

UR10 机械臂从货架上按红、绿、蓝的顺序拾取商品，放入购物篮。顶视相机读取 RGB 像素，按颜色计算商品中心，控制程序再将中心坐标转换为抓取位置。

![机械臂从货架抬起红色商品](evidence/04_lift.png)

## 运行

1. 在 CoppeliaSim Edu 4.11 中选择 **File → Open scene**，打开 [Shopping.ttt](Shopping.ttt)。
2. 点击播放。场景内已包含 [Lua 控制程序](Shopping.lua)，无需另装 Python。
3. 完成后仿真自动暂停，控制台显示 `PASS 3/3`。点击停止复位，再播放可重试。

## 复现实验

停止仿真后，按 [首轮日志](evidence/run1.txt) 或其他轮次首行的 `Initial Y`，依次修改 `cuboid`（红）、`itemB`（绿）、`itemC`（蓝）的世界 Y 坐标，单位为米。保持其余参数不变。

三种颜色的六种排列各测试一次，18 件均通过入篮检查。RG2 通过接近检测后使用附着约束搬运商品，释放后由物理引擎模拟下落。结果仅适用于该仿真设置。

- [认知科学实验报告（Word）](机器人从货架取物放入购物篮.docx)
- [截图和原始日志](evidence/) · [取放数据](evidence/motion.csv)
- 可选：安装 NumPy 和 Pillow 后运行 `python evidence/analysis_data.py`，可从原图和日志重新生成两份 CSV。亮度和遮挡为离线图像测试。

场景改编自 CoppeliaSim 的 `smoothMovementsInFkAndIk` 示例，使用 UR10 和 RG2 模型。第三方组件的权利归各自权利人所有。
