import Foundation

#if canImport(ImSDK_Plus)
import ImSDK_Plus
#endif

/// 一条会话消息（UI 用的简化模型）
struct ChatMsg: Identifiable {
    let id: String
    let isSelf: Bool
    let type: String          // text / image
    var text: String = ""
    var imageUrl: String = "" // 远端地址
    var localPath: String = "" // 本地路径
    var timeSec: Int64 = 0
    var status: String = "success" // sending / success / fail
    var sender: String = ""       // 发送方 IM 账号（仅接收消息时有意义）
}

/// 腾讯云 IM 薄封装，对应 uniapp subPages/goods/customer.vue 里 @tencentcloud/lite-chat 用到的能力：
/// 登录（userSig）、收发 C2C 文本/图片、拉取历史消息、实时消息监听。
/// iOS 依赖：Podfile 中 `pod 'TencentIMSDK'`（模块 ImSDK_Plus）。
enum ImService {

    private static var initedAppId = 0
    private static var loginUser: String?
    private static var loggedIn = false
    private static var localHistory: [String: [ChatMsg]] = [:]
    private static var listener: AnyObject?

    static var onNewMessages: (([ChatMsg]) -> Void)?

    static func isLoggedIn() -> Bool {
        #if canImport(ImSDK_Plus)
        return V2TIMManager.sharedInstance().getLoginStatus() == V2TIMLoginStatus.TIM_STATUS_LOGINED
        #else
        return loggedIn
        #endif
    }

    @discardableResult
    static func ensureInit(appId: Int) -> Bool {
        if appId <= 0 { return false }
        if initedAppId == appId { return true }
        #if canImport(ImSDK_Plus)
        let config = V2TIMSDKConfig()
        config.logLevel = V2TIMLogLevel.LOG_WARN
        let ok = V2TIMManager.sharedInstance().initSDK(appId, config: config)
        if ok { initedAppId = appId }
        return ok
        #else
        initedAppId = appId
        return true
        #endif
    }

    static func login(userId: String, userSig: String, cb: @escaping (Bool, String?) -> Void) {
        if userId.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || userSig.isEmpty {
            cb(false, "缺少 IM 登录参数")
            return
        }
        if loginUser == userId && isLoggedIn() {
            cb(true, nil)
            return
        }
        #if canImport(ImSDK_Plus)
        V2TIMManager.sharedInstance().login(userId, userSig: userSig, succ: {
            loginUser = userId
            DispatchQueue.main.async { cb(true, nil) }
        }, fail: { code, desc in
            DispatchQueue.main.async { cb(false, desc ?? "IM 登录失败") }
        })
        #else
        loginUser = userId
        loggedIn = true
        cb(true, nil)
        #endif
    }

    static func addListener() {
        #if canImport(ImSDK_Plus)
        if listener == nil {
            let l = ImAdvancedListener()
            listener = l
            V2TIMManager.sharedInstance().addAdvancedMsgListener(listener: l)
        }
        #endif
    }

    static func removeListener() {
        #if canImport(ImSDK_Plus)
        if let l = listener as? V2TIMAdvancedMsgListener {
            V2TIMManager.sharedInstance().removeAdvancedMsgListener(listener: l)
        }
        listener = nil
        #endif
    }

    static func sendText(_ text: String, to: String, cb: @escaping (Bool, String?) -> Void) {
        if to.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { cb(false, "消息发送失败"); return }
        #if canImport(ImSDK_Plus)
        send(text: text, to: to, cb: cb)
        #else
        let msg = ChatMsg(id: UUID().uuidString, isSelf: true, type: "text", text: text, timeSec: Int64(Date().timeIntervalSince1970))
        localHistory[to, default: []].append(msg)
        cb(true, nil)
        #endif
    }

    static func sendImage(_ path: String, to: String, cb: @escaping (Bool, String?) -> Void) {
        if to.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { cb(false, "消息发送失败"); return }
        #if canImport(ImSDK_Plus)
        send(imagePath: path, to: to, cb: cb)
        #else
        let msg = ChatMsg(id: UUID().uuidString, isSelf: true, type: "image", localPath: path, timeSec: Int64(Date().timeIntervalSince1970))
        localHistory[to, default: []].append(msg)
        cb(true, nil)
        #endif
    }

    #if canImport(ImSDK_Plus)
    private static func send(text: String, to: String, cb: @escaping (Bool, String?) -> Void) {
        guard let msg = V2TIMManager.sharedInstance().createTextMessage(text) else { cb(false, "消息发送失败"); return }
        V2TIMManager.sharedInstance().sendMessage(msg, receiver: to, groupID: nil, priority: V2TIMPriority.TIM_PRIORITY_DEFAULT, onlineUserOnly: false, offlinePushInfo: nil, progress: nil, succ: {
            DispatchQueue.main.async { cb(true, nil) }
        }, fail: { _, desc in
            DispatchQueue.main.async { cb(false, desc ?? "消息发送失败") }
        })
    }

    private static func send(imagePath: String, to: String, cb: @escaping (Bool, String?) -> Void) {
        guard let msg = V2TIMManager.sharedInstance().createImageMessage(imagePath) else { cb(false, "消息发送失败"); return }
        V2TIMManager.sharedInstance().sendMessage(msg, receiver: to, groupID: nil, priority: V2TIMPriority.TIM_PRIORITY_DEFAULT, onlineUserOnly: false, offlinePushInfo: nil, progress: nil, succ: {
            DispatchQueue.main.async { cb(true, nil) }
        }, fail: { _, desc in
            DispatchQueue.main.async { cb(false, desc ?? "消息发送失败") }
        })
    }
    #endif

    /// 拉历史消息：从最新往前拉
    static func history(to: String, count: Int = 100, cb: @escaping ([ChatMsg]?, String?) -> Void) {
        #if canImport(ImSDK_Plus)
        V2TIMManager.sharedInstance().getC2CHistoryMessageList(to, count: count, lastMsg: nil, succ: { list in
            let msgs = (list ?? []).map { toChatMsg($0) }
            DispatchQueue.main.async { cb(msgs, nil) }
        }, fail: { _, desc in
            DispatchQueue.main.async { cb(nil, desc ?? "加载历史消息失败") }
        })
        #else
        cb(localHistory[to] ?? [], nil)
        #endif
    }

    #if canImport(ImSDK_Plus)
    static func toChatMsg(_ m: V2TIMMessage) -> ChatMsg {
        let selfMsg = m.isSelf
        let elemType = m.elemType
        // iOS SDK 的 V2TIMMessage.timestamp 为 UInt32 秒级时间戳，需先转 Int64 再取秒
        let time = Int64(m.timestamp)
        let sender = m.sender ?? ""
        if elemType == V2TIMElemType.ELEM_TYPE_IMAGE {
            let url = m.imageElem?.imageList?.first?.url ?? ""
            return ChatMsg(id: m.msgID ?? "\(time)-\(m.random)", isSelf: selfMsg, type: "image",
                           imageUrl: url, localPath: m.imageElem?.path ?? "", timeSec: time,
                           status: m.status == V2TIMMessageStatus.MSG_STATUS_SEND_FAIL ? "fail" : "success",
                           sender: sender)
        }
        if elemType == V2TIMElemType.ELEM_TYPE_TEXT {
            return ChatMsg(id: m.msgID ?? "\(time)-\(m.random)", isSelf: selfMsg, type: "text",
                           text: m.textElem?.text ?? "", timeSec: time, sender: sender)
        }
        return ChatMsg(id: m.msgID ?? "\(time)-\(m.random)", isSelf: selfMsg, type: "text",
                       text: "[暂不支持的消息类型]", timeSec: time, sender: sender)
    }
    #endif

    #if canImport(ImSDK_Plus)
    private final class ImAdvancedListener: NSObject, V2TIMAdvancedMsgListener {
        func onRecvNewMessage(msg: V2TIMMessage) {
            let m = ImService.toChatMsg(msg)
            DispatchQueue.main.async { ImService.onNewMessages?([m]) }
        }

        func onRecvC2CReadReceipt(_ receiptList: [V2TIMMessageReceipt]) {}
    }
    #endif
}