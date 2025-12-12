import SwiftUI

// MARK: - 1. 颜色系统 (Color System)
extension Color {
  static let cybCyan = Color(red: 0.0, green: 0.95, blue: 1.0)      // 核心青
  static let cybMagenta = Color(red: 1.0, green: 0.0, blue: 0.8)   // 警告洋红
  static let cybAcid = Color(red: 0.8, green: 1.0, blue: 0.0)      // 酸性绿 (数据流)
  static let cybDark = Color(red: 0.05, green: 0.05, blue: 0.08)   // 深渊黑底
  static let cybGrid = Color(red: 0.1, green: 0.2, blue: 0.3)      // 网格暗色
}

// MARK: - 2. 机甲边框形状 (Mech Frame Shape)
// 用于输入框和面板，带有切角的工业设计感
struct MechFrameShape: Shape {
  func path(in rect: CGRect) -> Path {
    var path = Path()
    let w = rect.width
    let h = rect.height
    let cut: CGFloat = 20
    
    path.move(to: CGPoint(x: 0, y: cut))
    path.addLine(to: CGPoint(x: cut, y: 0))
    path.addLine(to: CGPoint(x: w - cut, y: 0))
    path.addLine(to: CGPoint(x: w, y: cut))
    path.addLine(to: CGPoint(x: w, y: h - cut * 1.5)) // 右下角切得大一点
    path.addLine(to: CGPoint(x: w - cut, y: h))
    path.addLine(to: CGPoint(x: 0, y: h))
    path.closeSubpath()
    return path
  }
}

// MARK: - 3. 通用切角形状 (Cut Corner Shape)
// 用于按钮
struct CutCornerShape: Shape {
  var cutSize: CGFloat = 15
  func path(in rect: CGRect) -> Path {
    var path = Path()
    path.move(to: CGPoint(x: rect.minX + cutSize, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
    path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - cutSize))
    path.addLine(to: CGPoint(x: rect.maxX - cutSize, y: rect.maxY))
    path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
    path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + cutSize))
    path.closeSubpath()
    return path
  }
}

// MARK: - 4. 装饰性微文本 (Flavor Text)
struct FlavorText: View {
  let text: String
  var body: some View {
    Text(text)
      .font(.system(size: 8, weight: .bold, design: .monospaced))
      .foregroundColor(Color.white.opacity(0.3))
  }
}

// MARK: - 5. 动态背景网格 (Hex Grid Background)
struct HexGridBackground: View {
  var body: some View {
    GeometryReader { geo in
      ZStack {
        Color.cybDark.ignoresSafeArea()
        
        // 绘制斜线网格
        Path { path in
          let width = geo.size.width
          let height = geo.size.height
          let spacing: CGFloat = 40
          
          for x in stride(from: -width, to: width * 2, by: spacing) {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x - height * 0.5, y: height))
          }
        }
        .stroke(Color.cybCyan.opacity(0.03), lineWidth: 1)
        
        // 噪点纹理覆盖 (模拟老旧显示器)
        Color.black.opacity(0.2)
      }
    }
  }
}

// MARK: - 6. 侧边刻度尺 (Side Ruler)
struct SideRuler: View {
  var body: some View {
    VStack(spacing: 4) {
      ForEach(0..<40) { i in
        Rectangle()
          .fill(i % 5 == 0 ? Color.cybCyan : Color.gray.opacity(0.3))
          .frame(width: i % 5 == 0 ? 12 : 6, height: 2)
      }
    }
    .frame(width: 20)
  }
}
