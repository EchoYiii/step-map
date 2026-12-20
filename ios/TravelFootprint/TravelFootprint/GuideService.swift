import Foundation

/// 攻略生成：配置了 OpenAI 兼容接口时走在线模型，否则使用离线模板引擎
enum GuideService {

    static let styleOptions = ["人文", "自然", "美食", "地标", "慢节奏", "亲子"]

    static func generate(place: String, days: Int, styles: [String], settings: AppSettings) async -> (text: String, online: Bool) {
        let safeDays = max(1, min(30, days))
        let styleList = styles.isEmpty ? ["人文"] : styles
        if settings.llmReady, let text = await requestOnline(place: place, days: safeDays, styles: styleList, settings: settings) {
            return (text, true)
        }
        return (LocalGuide.generate(place: place, days: safeDays, styles: styleList), false)
    }

    // MARK: 在线模型（OpenAI 兼容 /chat/completions）

    private static func requestOnline(place: String, days: Int, styles: [String], settings: AppSettings) async -> String? {
        var base = settings.llmEndpoint.trimmingCharacters(in: .whitespacesAndNewlines)
        while base.hasSuffix("/") { base.removeLast() }
        guard let url = URL(string: base + "/chat/completions") else { return nil }

        let system = "你是一位资深旅行规划师。请用简体中文、纯文本（不要使用 Markdown 符号、星号或井号）分节输出一份实用的旅行攻略，包含：行前准备、每日行程（Day 1 到 Day N，每天 3 条以内）、美食清单、实用贴士、预算参考。"
        let user = "目的地：\(place)\n天数：\(days) 天\n偏好：\(styles.joined(separator: "、"))\n请给出简洁、具体、可执行的攻略。"

        let payload: [String: Any] = [
            "model": settings.llmModel.trimmingCharacters(in: .whitespacesAndNewlines),
            "messages": [
                ["role": "system", "content": system],
                ["role": "user", "content": user]
            ],
            "temperature": 0.8
        ]
        guard let body = try? JSONSerialization.data(withJSONObject: payload) else { return nil }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(settings.llmKey.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        request.httpBody = body

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return nil }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let choices = json["choices"] as? [[String: Any]],
                  let first = choices.first,
                  let message = first["message"] as? [String: Any],
                  let content = message["content"] as? String else { return nil }
            let cleaned = content.trimmingCharacters(in: .whitespacesAndNewlines)
            return cleaned.isEmpty ? nil : cleaned
        } catch {
            return nil
        }
    }
}

/// 离线攻略生成：按偏好与天数拼装一份结构完整的行程草稿
enum LocalGuide {

    private static let pools: [String: [String]] = [
        "人文": ["博物馆与老城街区慢慢逛", "历史建筑与寺院巡礼", "在地市集与手作小店", "老街巷与书店巡游", "看一场本地演出或展览"],
        "自然": ["城市公园与观景台", "近郊山海步道轻徒步", "日出 / 日落机位打卡", "湖边或河边慢走", "植物园与花园"],
        "美食": ["本地早市与街头小吃", "提前排队的招牌老店", "咖啡馆与甜品店小憩", "夜市扫街", "学做一道当地家常菜"],
        "地标": ["城市地标合影打卡", "天际线观景台看全景", "夜景散步路线", "经典机位一日收藏", "地标周边的历史街区"],
        "慢节奏": ["睡到自然醒 + 街角早餐", "书店与茶馆消磨下午", "按摩 / 温泉放松", "无目的地散步两小时", "阳台或河畔发呆看云"],
        "亲子": ["科技馆或自然博物馆", "动物园 / 海洋馆", "亲子手作体验课", "公园野餐与骑车", "儿童剧场或主题乐园"]
    ]

    private static let foods = ["本地人常去的早餐铺", "一道招牌主食", "当季水果与甜品", "夜市里的两样小吃", "一顿不赶时间的正餐"]
    private static let tips = ["热门景点尽量早上去，人少光线也好", "住宿选在地铁 / 交通枢纽附近，节省路上时间", "每天留出 2 小时空白，给偶遇的风景", "提前把门票与需要预约的项目确认好", "下载离线地图，备一点现金以防万一"]
    private static let packs = ["证件与支付工具", "舒适好走的鞋", "充电宝与转换插头", "常用药品与创可贴", "折叠伞或轻便外套"]

    static func generate(place: String, days: Int, styles: [String]) -> String {
        let seed = abs(place.hashValue)
        let activeStyles = styles.isEmpty ? ["人文"] : styles
        var lines: [String] = []

        lines.append("【目的地】\(place)")
        lines.append("【行程时长】\(days) 天")
        lines.append("【偏好】\(activeStyles.joined(separator: " · "))")
        lines.append("")

        lines.append("▍行前准备")
        lines.append("· 证件：身份证 / 护照、必要的签证与预约凭证")
        lines.append("· 住宿：优先选交通便利、评价稳定的区域，第一天少折腾")
        lines.append("· 预算：按每天 \(300 + (seed % 4) * 100) – \(600 + (seed % 5) * 100) 元估算（不含大交通）")
        lines.append("")

        lines.append("▍每日行程")
        for day in 1...days {
            lines.append(dayTitle(day: day, total: days, place: place))
            if days == 1 {
                lines.append("  上午 · \(pick(activeStyles, 0, seed))")
                lines.append("  下午 · \(pick(activeStyles, 1, seed + 3))")
                lines.append("  晚上 · 找一家本地餐馆，慢慢吃一顿")
            } else if day == 1 {
                lines.append("  抵达 \(place)，办理入住、放下行李")
                lines.append("  下午 · \(pick(activeStyles, 0, seed))")
                lines.append("  晚上 · 住处附近随意走走，吃顿当地菜")
            } else if day == days {
                lines.append("  上午 · 买点伴手礼，去还没去够的地方再看一眼")
                lines.append("  下午 · 整理行李，预留充足时间前往车站 / 机场")
            } else {
                lines.append("  上午 · \(pick(activeStyles, day, seed))")
                lines.append("  下午 · \(pick(activeStyles, day + 1, seed))")
                lines.append("  晚上 · \(foods[(seed + day) % foods.count])")
            }
            lines.append("")
        }

        lines.append("▍美食清单")
        for i in 0..<3 {
            lines.append("· \(foods[(seed + i * 2) % foods.count])")
        }
        lines.append("")

        lines.append("▍实用贴士")
        for i in 0..<3 {
            lines.append("· \(tips[(seed + i) % tips.count])")
        }
        lines.append("")

        lines.append("▍行李清单")
        for i in 0..<4 {
            lines.append("· \(packs[(seed + i) % packs.count])")
        }
        lines.append("")

        lines.append("—— 由离线攻略引擎生成，可按自己的节奏随意调整 ——")
        return lines.joined(separator: "\n")
    }

    private static func dayTitle(day: Int, total: Int, place: String) -> String {
        if total > 1 && day == 1 { return "Day 1 · 抵达 \(place)" }
        if total > 1 && day == total { return "Day \(day) · 收尾与返程" }
        return "Day \(day) · \(place)深度日"
    }

    private static func pick(_ styles: [String], _ index: Int, _ seed: Int) -> String {
        let style = styles[index % styles.count]
        let pool = pools[style] ?? pools["人文"] ?? ["随意走走"]
        return pool[(seed + index) % pool.count]
    }
}
