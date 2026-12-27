# 经典机型测试数据

所有新增记录均标记为示例。以下四条取材自公开航线和机型资料。AA80 保留 2019 年 9 月 4 日及计划出发 09:00。其他日期、实际起降时刻、座位、航站楼及登机口等是测试数据，不代表真实旅客经历。PC-12 未确认子型号，仅记录系列。

- JS156 沈阳桃仙 → 平壤顺安，Tu-204-300 [P-632 航迹](https://www.airnavradar.com/data/registration/P-632)
- AA80 达拉斯沃思堡 → 芝加哥奥黑尔，MD-80 系列 MD-83 [美国航空退役计划](https://news.aa.com/news/news-details/2019/American-Airlines-Announces-Schedule-of-Final-MD-80-Revenue-Flights/) · [当日飞机 N984TW](https://www.jetphotos.com/photo/9441742)
- 4B561 阿拉莫萨 → 丹佛，Pilatus PC-12 [FlightAware](https://www.flightaware.com/live/flight/BTQ561)
- HA216 檀香山 → 卡胡卢伊，B717-200 [飞行体验](https://www.sanspotter.com/hawaiian-airlines-717-200-extra-comfort/)

另外六条为组合测试，未逐班核实。HA225 测试反向航线，JL509 测试 MD-90-30，LH404 测试 A340-600，BA285 测试 B747-400，QF11 测试 A380-800 跨日期变更线，DL415 测试 B757-200。

## 真机复测

用 Release 配置、飞行模式启动。展开后选择最近添加，快速连续上下滑至首尾，减速期间反向滑动，再点击一张票。检查票底是否露出重影、停稳后地球高亮是否跟随、返回时是否保留位置。半途切到窄屏再展开，检查选中项。建议使用 Instruments 的 Animation Hitches 记录掉帧。工程自检仅覆盖布局连续性、渲染尺寸和数据一致性。
