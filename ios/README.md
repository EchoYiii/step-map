# 旅行足迹 · 原生 iOS App（SwiftUI）

这是「旅行足迹」的原生 iOS 版本：一个真正可以安装到 iPhone 的 App（SwiftUI + MapKit + SceneKit + PhotosUI），不依赖网页容器、不依赖任何第三方库。

> 之前的 `旅行足迹-iOS-demo.html` 是网页原型，保持原样未删除；原生工程在 `ios/TravelFootprint/`。

## 一、环境要求

- 一台 Mac，安装 **Xcode 16 或更新版本**（工程使用了 Xcode 16 的文件夹同步格式，objectVersion 77）
- iPhone 系统 **iOS 17.0 及以上**（模拟器同样可运行）

## 二、运行到 iPhone

1. 在 Mac 上双击打开 `ios/TravelFootprint/TravelFootprint.xcodeproj`
2. 左侧选中项目 `TravelFootprint` → Targets 里的 `TravelFootprint` → **Signing & Capabilities**
   - 勾选 `Automatically manage signing`
   - `Team` 选择你自己的 Apple ID（免费个人团队即可，真机调试有效期 7 天）
   - 如果提示 Bundle ID 冲突，把 `Bundle Identifier` 改成 `com.你的名字.travelfootprint`
3. 数据线连接 iPhone（或同一 Wi-Fi 下选择设备），顶部设备选择你的 iPhone，点 ▶ Run
4. 首次安装后，在 iPhone「设置 → 通用 → VPN 与设备管理」里信任你的开发者证书，再回到桌面打开 App

工程使用了「文件夹同步」：`TravelFootprint/` 目录下新增的 `.swift`、资源文件会自动加入编译，不需要手动改工程文件。

### 如果工程打不开（兜底方案）

极少数 Xcode 版本对 objectVersion 77 不兼容时，可以手动新建工程：

1. Xcode → File → New → Project → iOS → App，名称填 `TravelFootprint`，Interface 选 **SwiftUI**，Language 选 **Swift**，取消勾选 Core Data / Tests
2. 删除模板生成的 `ContentView.swift`，把 `TravelFootprint/` 目录下所有 `.swift` 文件、`Resources/`、`Assets.xcassets` 拖进新工程（勾选 Copy items if needed、Add to target）
3. 在 Target → General 里确认 App Icon 为 `AppIcon`；在 Info 里加一条 `NSPhotoLibraryUsageDescription`（读取相册照片以记录旅行足迹）
4. 再按上面的步骤选 Team 运行

## 三、目录结构

```
ios/TravelFootprint/
├── TravelFootprint.xcodeproj/         Xcode 工程
└── TravelFootprint/
    ├── TravelFootprintApp.swift       入口 + 底部导航
    ├── Theme.swift                    Pastel Soft 设计变量、日期格式
    ├── Models.swift                   照片 / 旅程 / 心愿 / 设置等模型
    ├── GeoStore.swift                 内置地理数据加载、点在多边形内判断、坐标→板块定位
    ├── AppState.swift                 全局状态与本地持久化、导入整理、日历热力统计
    ├── PhotoImporter.swift            EXIF 拍摄时间 / GPS 读取、地名反查、图片压缩
    ├── GuideService.swift             攻略生成：离线引擎 + 可选 OpenAI 兼容在线模型
    ├── Feedback.swift                 触觉与音效反馈
    ├── Components.swift               通用组件（按钮、标签、Toast、卡片样式）
    ├── GlobeView.swift                SceneKit 3D 地球仪 + 实时绘制的球面贴图
    ├── HomeView.swift                 足迹主页（地球仪、快捷入口、高光足迹、回忆日历）
    ├── HeatmapView.swift              GitHub 风格年度热力图
    ├── MapFocusView.swift             全屏点亮地图（详情卡片、点亮/取消、随笔、加照片）
    ├── PolygonMapView.swift           MKMapView 多边形着色封装
    ├── RegionPickerSheet.swift        地点搜索选择器
    ├── BatchImportView.swift          批量导入照片 → 识别地点 → 自动生成旅程
    ├── TripsView.swift                旅程时间轴
    ├── TripEditorView.swift           补录旅程
    ├── TripDetailView.swift           旅程详情、随笔、照片增删与预览
    ├── WishView.swift                 心愿列表、攻略生成、攻略详情
    ├── ProfileView.swift              我的、照片回忆、AI 服务设置
    ├── Resources/geo.json             世界 215 个国家 / 中国 34 个省级 / 成都 20 个城区板块边界
    └── Assets.xcassets/               App 图标（1024）与主题色
```

## 四、功能对照

| 能力 | 原生实现 |
| --- | --- |
| 点亮地图（世界 / 中国 / 城市三级） | 全屏 `MKMapView`，板块多边形按到访次数 1–5 着色（五级粉色），点击弹出详情卡 |
| 二次确认点亮 / 取消点亮 | 详情卡内选择到访次数后点「点亮」，取消点亮有确认弹窗 |
| 3D 地球仪 | SceneKit 球体 + 按点亮数据实时绘制的 1800×900 贴图，自转、单指拖拽、双指缩放，点击展开全屏地图 |
| 板块随笔 | 详情卡直接输入，随板块保存 |
| 高光足迹 | 主页横向卡片，按到访次数排序，点击直达对应层级并定位到该板块 |
| 回忆日历热力图 | 主页年度热力图，旅程天数 + 照片共同计入，次数越多颜色越深 |
| 导入照片自动识别地点 | 手动从相册多选（最多 30 张）→ EXIF GPS 定位 → 点在多边形内匹配板块 → 无匹配时系统反查地名 → 手动兜底 |
| 照片自动生成 / 合并旅程 | 按地点 + 日期分组，20 天内自动合并，照片归属到旅程 |
| 旅程时间轴 | 按年份倒序，卡片展示日期、天数、地点、随笔与照片缩略图 |
| 补录旅程 | 名称、目的地（地点选择器）、起止日期、表情、随笔 |
| 旅程里加照片 | 旅程详情内直接多选相册，自动归入该旅程并扩展日期范围 |
| 心愿与攻略 | 心愿列表；攻略生成支持目的地、天数、6 种偏好、表情、备注；攻略可查看、重新生成、删除 |
| 触觉 / 音效 | 点亮成功、选择等场景有对应反馈，可在「我的」中开关 |

## 五、数据存储

- 结构化数据：`Documents/state.json`（点亮次数、旅程、随笔、心愿、设置）
- 照片文件：`Documents/Photos/<id>.jpg`（导入时压缩到最长边 1600px）
- 纯本地存储，不联网、不需要登录；首次启动带一份示例数据方便预览，可在「我的 → 清空全部数据」一键移除

## 六、和网页版不同的地方（有意为之）

1. **地图**：腾讯地图 GL JS 换成了 Apple 地图（MapKit），不需要申请 Key，也不需要代理域名；板块着色改为原生多边形叠加。
2. **云登录 / 云同步**：没有迁移。原生端没有浏览器里的 WorkBuddy 登录 SDK，当前所有数据都在本机。
3. **AI 攻略**：默认为内置「离线攻略引擎」（按目的地、天数、偏好生成结构完整的行程草稿，不联网）。想用在线大模型时，在「我的 → AI 服务」填入任意 OpenAI 兼容接口的地址、Key、模型名即可，三项留空则回到离线模式；Key 仅保存在本机。
4. **照片地点识别只保留 GPS**：用 EXIF GPS 定位 + 系统地名反查，匹配不到或无 GPS 的照片由用户手动指定，不上传照片、不做 AI 视觉识别。

## 七、后续可以接着做

- 接入云端账号与同步（需要后端接口或原生 SDK）
- 桌面小组件、iCloud 备份、Live Activity 等系统能力
