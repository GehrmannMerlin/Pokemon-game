# 凯那市、紫堇市瓦屋顶与对战帐篷

套用 [项目约束](../AGENTS.md#3d-建筑与瓦屋顶)。以原版 Emerald 图集为准，先识别坡型再切取纹理；这次只改外观，不改地图 JSON、房屋占地、门的触发格、室内布局或镜头跟随。

- **凯那市**：三处紫瓦建筑（姓名鉴定师家、南侧民宅和相邻建筑）采用独立前后坡、脊瓦、瓦排、两侧檐口与封闭山墙；绿色粉丝俱乐部保留原版四坡，不套成双坡。博物馆等原本的平顶和船厂金属屋面不换瓦。
- **紫堇市**：自行车店和两栋民居的粉瓦按各自前后坡铺设。游戏厅保留原有分段金属屋面，灰顶附楼按平顶女儿墙处理，不把它们当成同一种瓦房。
- **对战帐篷**：凯那市和绿茵镇都调用已验收的 V4.1 圆柱玻璃模型（白色上、下壳，中央玻璃片，八柱，四根侧柱从上到下连续外扩，圆形天窗和入口门厅）。各自仍从自己的原图取得标志与配色；不是第二个近似圆顶模型。

验收先对比实际 Godot 模型的正面、背面、侧斜面，再看正常游玩镜头。下列几何专项直接从场景网格取样，检查前后坡起伏、两处帐篷的同型壳体和玻璃、原版门口位置：

```sh
godot --headless --path . --script tests/tiled_roof_geometry_test.gd
godot --headless --path . --script tests/verdanturf_exterior_test.gd
godot --headless --path . --script tests/mauville_exterior_3d_test.gd
godot --headless --path . --script tests/slateport_map_data_test.gd
```
