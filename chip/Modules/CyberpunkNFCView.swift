import SwiftUI

// MARK: - 旋转的核心 HUD 组件
struct RotatingCoreHUD: View {
  @Binding var isScanning: Bool // 绑定到状态，决定是否高亮/加速
  @State private var rotation: Double = 0
  
  var body: some View {
    ZStack {
      // 外圈虚线
      Circle()
        .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 15]))
        .frame(width: 220, height: 220)
        .foregroundColor(.cybCyan.opacity(0.15))
        .rotationEffect(.degrees(rotation))
      
      // 中圈实线 (扫描时变色)
      Circle()
        .trim(from: 0, to: 0.7)
        .stroke(isScanning ? Color.cybMagenta : Color.cybCyan.opacity(0.4), lineWidth: 2)
        .frame(width: 180, height: 180)
        .rotationEffect(.degrees(-rotation * 1.5))
        .shadow(color: isScanning ? .cybMagenta : .clear, radius: 10)
      
      // 核心三角
      Image(systemName: "triangle")
        .font(.system(size: 40))
        .foregroundColor(.cybAcid)
        .opacity(0.8)
        .blur(radius: 2)
        .scaleEffect(isScanning ? 1.2 : 1.0)
        .animation(.spring(), value: isScanning)
    }
    .onAppear {
      withAnimation(.linear(duration: 20).repeatForever(autoreverses: false)) {
        rotation = 360
      }
    }
  }
}

// MARK: - 主视图
struct CyberpunkNFCView: View {
  // 引用 NFC 逻辑控制器
  @StateObject private var nfcManager = NFCManager()
  @State private var inputText: String = "Hellow World !!!"
  
  var body: some View {
    ZStack {
      // L0: 背景
      HexGridBackground().ignoresSafeArea()
      
      // L1: 装饰层 (填补空隙)
      HStack {
        SideRuler().padding(.leading, 5)
        Spacer()
        SideRuler().padding(.trailing, 5)
      }
      .opacity(0.6)
      
      // L2: 主内容
      VStack(spacing: 0) {
        
        // --- Header 头部 ---
        HStack(alignment: .bottom) {
          VStack(alignment: .leading, spacing: 2) {
            Text("NEURAL_LINK")
              .font(.system(size: 10, weight: .bold, design: .monospaced))
              .foregroundColor(.cybAcid)
            Text("CHIP NFC v1.0")
              .font(.system(size: 24, weight: .black, design: .monospaced))
              .italic()
              .foregroundColor(.white)
          }
          Spacer()
          // 右上角状态
          VStack(alignment: .trailing) {
            HStack(spacing: 2) {
              ForEach(0..<5) { _ in
                Rectangle().fill(Color.cybCyan).frame(width: 6, height: 10)
              }
            }
            Text("VOLT: 12.4V")
              .font(.system(size: 8, design: .monospaced))
              .foregroundColor(.cybCyan)
          }
        }
        .padding(.horizontal, 20)
        .padding(.top, 10)
        
        Divider()
          .background(Color.cybCyan)
          .padding(.vertical, 10)
          .opacity(0.5)
        
        // --- 核心视觉区域 (动态 HUD + 日志) ---
        ZStack {
          // 背景旋转 HUD
          RotatingCoreHUD(isScanning: $nfcManager.isScanning)
          
          // 中间信息卡片
          VStack(alignment: .leading) {
            HStack {
              // 这里的圆点颜色逻辑保持不变
              Circle()
                .fill(nfcManager.isScanning ? Color.red : Color.gray)
                .frame(width: 6, height: 6)
              
              Text("LIVE_DATA_FEED")
                .font(.system(size: 8, weight: .bold))
                .foregroundColor(.gray)
              Spacer()
            }
            .padding(.bottom, 4)
            
            // --- 修复开始: 使用 ScrollViewReader 替代旋转 Hack ---
            ScrollViewReader { proxy in
              ScrollView {
                VStack(alignment: .leading) {
                  Text(nfcManager.logText)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.cybAcid)
                    .lineSpacing(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id("LogTextTop") // 给文本一个 ID，或者我们在底部加个锚点
                  
                  // 这是一个看不见的锚点，用于自动滚动到底部
                  Color.clear
                    .frame(height: 1)
                    .id("BottomAnchor")
                }
              }
              // 监听日志变化，自动滚动到锚点
              .onChange(of: nfcManager.logText) { _, _ in
                withAnimation {
                  proxy.scrollTo("BottomAnchor", anchor: .bottom)
                }
              }
            }
            // --- 修复结束 ---
          }
          .padding(10)
          .frame(height: 160)
          .background(Color.black.opacity(0.55))
          .overlay(
            RoundedRectangle(cornerRadius: 4)
              .stroke(Color.gray.opacity(0.3), lineWidth: 1)
          )
          .padding(.horizontal, 40)
        }
        .frame(maxHeight: .infinity) // 占据中间所有空间
        
        // --- 底部控制区 ---
        VStack(spacing: 20) {
          
          // 输入框
          HStack {
            Text(">")
              .foregroundColor(.cybMagenta)
              .font(.system(.title3, design: .monospaced))
            
            TextField("INPUT_PAYLOAD", text: $inputText)
              .foregroundColor(.white)
              .font(.system(.body, design: .monospaced))
              .accentColor(.cybAcid)
            
            if !inputText.isEmpty {
              Button(action: { inputText = "" }) {
                Image(systemName: "xmark.circle.fill").foregroundColor(.gray)
              }
            }
          }
          .padding()
          .background(Color.black.opacity(0.6))
          .clipShape(MechFrameShape())
          .overlay(MechFrameShape().stroke(Color.cybCyan.opacity(0.6), lineWidth: 1.5))
          .padding(.horizontal, 20)
          
          // 按钮组
          HStack(spacing: 15) {
            // 扫描按钮 (实心高亮)
            Button(action: {
              hideKeyboard()
              nfcManager.startRead()
            }) {
              HStack {
                Image(systemName: "wave.3.right")
                Text("READ_TAG")
              }
              .font(.system(.headline, design: .monospaced))
              .fontWeight(.bold)
              .foregroundColor(.black)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 18)
              .background(Color.cybCyan)
              .clipShape(CutCornerShape())
              .shadow(color: .cybCyan.opacity(0.6), radius: 10)
            }
            
            // 写入按钮 (线框风格)
            Button(action: {
              hideKeyboard()
              nfcManager.startWrite(message: inputText)
            }) {
              HStack {
                Image(systemName: "square.and.arrow.down")
                Text("INJECT")
              }
              .font(.system(.headline, design: .monospaced))
              .fontWeight(.bold)
              .foregroundColor(.cybMagenta)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 18)
              .background(Color.black.opacity(0.8))
              .overlay(CutCornerShape().stroke(Color.cybMagenta, lineWidth: 2))
              .clipShape(CutCornerShape())
              .shadow(color: .cybMagenta.opacity(0.4), radius: 8)
            }
          }
          .padding(.horizontal, 20)
          
          // 底部装饰
          HStack {
            FlavorText(text: "SYS_ID: 884-2X")
            Spacer()
            FlavorText(text: "ENCRYPTED")
            Spacer()
            FlavorText(text: "VER: 1.0.0")
          }
          .padding(.horizontal, 30)
          .padding(.bottom, 10)
        }
        .padding(.bottom, 20)
        .background(
          LinearGradient(colors: [.clear, .black.opacity(0.95)], startPoint: .top, endPoint: .bottom)
        )
      }
    }
    .preferredColorScheme(.dark)
    .onTapGesture {
      hideKeyboard()
    }
  }
  
  // 收起键盘辅助方法
  private func hideKeyboard() {
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
  }
}

