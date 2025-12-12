import SwiftUI
import CoreNFC
import Combine

// 定义扫描意图
enum ScanMode {
  case read
  case write(String)
}

// MARK: - NFC 逻辑控制器
class NFCManager: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {
  
  // UI 绑定的状态
  @Published var logText: String = ">>> 系统内核已挂载_等待指令...\n"
  @Published var isScanning: Bool = false
  @Published var statusMessage: String = "STANDBY"
  
  var session: NFCNDEFReaderSession?
  var currentMode: ScanMode = .read
  
  // ------------------------------------------------
  // MARK: - 公共 API (供 UI 调用)
  // ------------------------------------------------
  
  func startRead() {
    guard NFCNDEFReaderSession.readingAvailable else {
      appendLog("[错误] 硬件未就绪 (请检查真机/权限)", type: .error)
      return
    }
    currentMode = .read
    startSession(alert: "正在扫描神经回路...")
  }
  
  func startWrite(message: String) {
    guard NFCNDEFReaderSession.readingAvailable else {
      appendLog("[错误] 硬件未就绪", type: .error)
      return
    }
    guard !message.isEmpty else {
      appendLog("[警告] 写入载荷为空", type: .warning)
      return
    }
    currentMode = .write(message)
    startSession(alert: "准备注入数据载荷...")
  }
  
  // ------------------------------------------------
  // MARK: - 内部逻辑
  // ------------------------------------------------
  
  private func startSession(alert: String) {
    // invalidateAfterFirstRead = false 允许我们在连接后进行多次读写操作
    session = NFCNDEFReaderSession(delegate: self, queue: nil, invalidateAfterFirstRead: false)
    session?.alertMessage = alert
    session?.begin()
    
    DispatchQueue.main.async {
      self.isScanning = true
      self.statusMessage = "SCANNING"
      self.appendLog("[系统] 启动 NFC 射频模块...")
    }
  }
  
  // 日志追加工具
  private func appendLog(_ text: String, type: LogType = .normal) {
    let formatter = DateFormatter()
    formatter.dateFormat = "HH:mm:ss"
    let timestamp = formatter.string(from: Date())
    
    let prefix = type == .error ? "[ERR]" : (type == .warning ? "[WRN]" : "[INF]")
    let newLog = "[\(timestamp)] \(prefix) \(text)\n"
    
    DispatchQueue.main.async {
      // 保持日志长度，模拟终端滚动
      if self.logText.count > 3000 {
        self.logText = String(self.logText.suffix(2000))
      }
      self.logText += newLog
    }
  }
  
  enum LogType { case normal, warning, error }
  
  // ------------------------------------------------
  // MARK: - CoreNFC Delegate 代理回调
  // ------------------------------------------------
  
  // 1. 会话结束/错误回调
  func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
    DispatchQueue.main.async {
      self.isScanning = false
      self.statusMessage = "TERMINATED"
      
      // 忽略用户手动取消的报错
      if let nfcError = error as? NFCReaderError, nfcError.code != .readerSessionInvalidationErrorUserCanceled {
        self.appendLog("[异常] 会话终止: \(error.localizedDescription)", type: .error)
      } else {
        self.appendLog("[系统] 操作已结束")
      }
    }
  }
  
  // 2. 检测到标签 (核心入口)
  func readerSession(_ session: NFCNDEFReaderSession, didDetect tags: [NFCNDEFTag]) {
    guard let tag = tags.first else { return }
    
    // 连接标签
    session.connect(to: tag) { [weak self] (error: Error?) in
      if let error = error {
        self?.handleError(session, msg: "连接失败: \(error.localizedDescription)")
        return
      }
      
      // 查询状态
      tag.queryNDEFStatus { (status: NFCNDEFStatus, capacity: Int, error: Error?) in
        if let error = error {
          self?.handleError(session, msg: "状态查询失败: \(error.localizedDescription)")
          return
        }
        
        self?.appendLog("[连接] 目标锁定 | 容量: \(capacity) bytes")
        
        // 根据模式分发任务
        switch self?.currentMode {
        case .read:
          self?.performRead(tag: tag, session: session)
        case .write(let text):
          self?.performWrite(tag: tag, session: session, status: status, text: text)
        case .none: break
        }
      }
    }
  }
  
  // 3. 必须实现的旧版协议存根 (防止编译器报错)
  func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {}
  
  // ------------------------------------------------
  // MARK: - 读写具体实现
  // ------------------------------------------------
  
  private func performRead(tag: NFCNDEFTag, session: NFCNDEFReaderSession) {
    tag.readNDEF { [weak self] (message: NFCNDEFMessage?, error: Error?) in
      if let error = error {
        self?.handleError(session, msg: "读取失败: \(error.localizedDescription)")
        return
      }
      
      guard let message = message else {
        self?.handleError(session, msg: "目标为空 (无数据)")
        return
      }
      
      var res = ""
      for (i, record) in message.records.enumerated() {
        res += "\n>> BLOCK_\(i) TYPE: \(String(data: record.type, encoding: .ascii) ?? "UNK")\n"
        // 尝试解析文本
        if let str = String(data: record.payload, encoding: .utf8) {
          // 智能去除 'en' 等语言前缀
          let cleanStr = (str.count > 3 && record.typeNameFormat == .nfcWellKnown) ? String(str.dropFirst(3)) : str
          res += "   CONTENT: \(cleanStr)"
        } else {
          res += "   HEX: \(record.payload.map { String(format: "%02hhx", $0) }.joined())"
        }
      }
      
      self?.finishSession(session, alert: "数据下载完成", log: "[成功] 数据提取完毕:\n\(res)")
    }
  }
  
  private func performWrite(tag: NFCNDEFTag, session: NFCNDEFReaderSession, status: NFCNDEFStatus, text: String) {
    if status == .notSupported { handleError(session, msg: "不支持 NDEF"); return }
    if status == .readOnly { handleError(session, msg: "目标只读锁定"); return }
    
    // 封装 URI Payload
    guard let payload = NFCNDEFPayload.wellKnownTypeURIPayload(string: text) else {
      handleError(session, msg: "载荷编码失败")
      return
    }
    let message = NFCNDEFMessage(records: [payload])
    
    tag.writeNDEF(message) { [weak self] error in
      if let error = error {
        self?.handleError(session, msg: "写入失败: \(error.localizedDescription)")
      } else {
        self?.finishSession(session, alert: "写入成功", log: "[成功] 数据已注入: \(text)")
      }
    }
  }
  
  // ------------------------------------------------
  // MARK: - 助手方法
  // ------------------------------------------------
  
  private func handleError(_ session: NFCNDEFReaderSession, msg: String) {
    session.invalidate(errorMessage: "错误")
    appendLog("[错误] \(msg)", type: .error)
  }
  
  private func finishSession(_ session: NFCNDEFReaderSession, alert: String, log: String) {
    session.alertMessage = alert
    session.invalidate()
    appendLog(log)
    DispatchQueue.main.async { self.statusMessage = "COMPLETED" }
  }
}
