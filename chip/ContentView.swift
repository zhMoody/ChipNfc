import SwiftUI


// 根入口
struct ContentView: View {
  var body: some View {
    CyberpunkNFCView()
  }
}


// 预览
struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
            .previewDevice("iPhone 14 Pro")
    }
}
