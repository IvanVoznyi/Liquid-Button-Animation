import SwiftUI

struct LiquidEffectView: View {

    // A boolean to track if the menu is open (true) or closed (false). This drives the animation.
    @State private var isAnimationRunning = false
    // A boolean to control the stacking order (zIndex) of the smaller button, making it tappable or not.
    @State private var isShowMenuItem: Bool = false
    
    // This closure property allows an external caller to define what should happen when the menu item is tapped.
    let onMenuItemTap: () -> Void

    // --- CONFIGURATION CONSTANTS ---
    // These constants define the sizes, offsets, and timing for the animation, making it easy to tweak.
    
    let containerSize = CGSize(width: 150, height: 150)// The size of the main menu's visual circle.
    let menuItemSize: CGFloat = 80                     // The diameter of the smaller menu item's visual circle.
    let offsetMenuItem: CGFloat = 15                   // An offset to adjust the tappable area of the smaller button.
    let offsetMenu: CGFloat = 10                       // An offset to adjust the tappable area of the main button.
    let topOffsetMenuItem: CGFloat = -140              // The vertical distance the menu item travels when the animation runs.
    let color: Color = Color(hex: "4a8fe7")            // The main color for the liquid effect, set via a custom hex initializer.
    let totalTime: Double = 1                          // The total response time (duration) for the spring animation.
    let percentageOfTime: Double = 0.25                // The fraction of the animation time to wait before adjusting the zIndex.
    
    // --- COMPUTED PROPERTIES ---
    // These properties calculate values based on the constants defined above.
    
    // Calculates the actual delay in seconds for showing/hiding the menu item's tappable area.
    var timeShowAndHideMenuItem: Double {
        return totalTime * percentageOfTime // It's 25% of the total animation time.
    }
    
    // Calculates the final tappable size for the smaller menu item button.
    var menuItemSizeAdjusted: CGFloat {
        return menuItemSize - offsetMenuItem // Makes the tappable area slightly smaller than the visual circle.
    }
    
    // Calculates the final height for the main menu button's tappable area.
    var menuHeightSize: CGFloat {
        return containerSize.height - offsetMenu
    }

    // Calculates the final width for the main menu button's tappable area.
    var menuWidthSize: CGFloat {
        return containerSize.width - offsetMenu
    }

    var body: some View {
        ZStack {
            // This TimelineView and Canvas combination is responsible for the visual liquid effect.
            TimelineView(.animation) { timeline in // A view that updates its content on every animation frame for smooth drawing.
                Canvas { context, size in // A view that provides a 2D drawing environment.
                    // These filters are the core of the liquid ("metaball") effect. They must be added in this order.
                    context.addFilter(.alphaThreshold(min: 0.5, color: color)) // Sharpens the result: pixels >50% opaque become solid color, others become transparent.
                    context.addFilter(.blur(radius: 10)) // Blurs the shapes drawn below, causing their edges to merge when they are close.

                    // Creates a new drawing layer so the filters above apply to everything drawn inside.
                    context.drawLayer { newContext in
                        // Finds the shape tagged with "menu" from the 'symbols' block below.
                        if let menu = context.resolveSymbol(id: "menu") {
                            // Draws the main menu circle in the center of the Canvas.
                            newContext.draw(menu, at: CGPoint(x: size.width / 2, y: size.height / 2))
                        }
                        // Finds the shape tagged with "menuItem".
                        if let menuItem = context.resolveSymbol(id: "menuItem") {
                            // Draws the smaller menu item circle in the center (its offset is applied in the symbol definition).
                            newContext.draw(menuItem, at: CGPoint(x: size.width / 2, y: size.height / 2))
                        }
                    }
                } symbols: {
                    // This is the main, stationary circle.
                    Circle()
                        .frame(width: containerSize.width, height: containerSize.height)
                        .tag("menu") // Assigns the ID "menu" so the Canvas can find and draw it.
                    
                    // This is the smaller circle that moves.
                    Circle()
                        .frame(width: menuItemSize, height: menuItemSize)
                        .offset(y: isAnimationRunning ? topOffsetMenuItem : 0)
                        .tag("menuItem") // Assigns the ID "menuItem" so the Canvas can find and draw it.
                }
            }

            Button(action: {
                withAnimation(.interactiveSpring(response: totalTime, dampingFraction: 0.7, blendDuration: 0.7)) {
                    isAnimationRunning.toggle()
                }
                // Schedules a task to run after a short delay.
                DispatchQueue.main.asyncAfter(deadline: .now() + timeShowAndHideMenuItem) {
                    isShowMenuItem.toggle()
                }
            }) {
                // It uses a ternary operator to conditionally choose the icon name:
                // if 'isShowMenuItem' is true, it shows "xmark"; otherwise, it shows "line.3.horizontal".
                Image(systemName: isShowMenuItem ? "xmark" : "line.3.horizontal")
                    .foregroundStyle(Color.white)
                    .frame(width: menuWidthSize, height: menuHeightSize)
                    .background(color)
                    .clipShape(Circle())
                    .font(Font.system(size: 50))
            }

            Button(action: {
                withAnimation(.interactiveSpring(response: totalTime, dampingFraction: 0.7, blendDuration: 0.7)) {
                    isAnimationRunning.toggle()
                }
                
                // Schedules a task to run after a short delay.
                DispatchQueue.main.asyncAfter(deadline: .now() + timeShowAndHideMenuItem) {
                    isShowMenuItem.toggle() // Hides the button by sending it to the back layer.
                }
                
                onMenuItemTap()
            }) {
                Image(systemName: "heart.fill")
                    .foregroundStyle(Color.white)
                    .font(Font.system(size: 20))
                    .frame(width: menuItemSizeAdjusted, height: menuItemSizeAdjusted)
            }
            .offset(y: isAnimationRunning ? topOffsetMenuItem : 0)
            .zIndex(isShowMenuItem ? 1 : -1) // Controls the view's front-to-back order. 1 is in front (tappable), -1 is in back (hidden).
        }
        .frame(width: 300, height: 500)
        .background(Color.white)
        .ignoresSafeArea()
    }
}

extension Color {
    // A custom initializer that allows creating a Color from a hex string (e.g., "4a8fe7").
    init(hex: String) {
        // Cleans the input string by removing non-alphanumeric characters like "#".
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        // A variable to store the integer representation of the hex string.
        var int: UInt64 = 0
        // A Scanner object to parse the hex string into the integer variable.
        unsafe Scanner(string: hex).scanHexInt64(&int)
        // Declares constants for the alpha, red, green, and blue color components.
        let a, r, g, b: UInt64
        // A switch statement to handle different hex string lengths (e.g., "FFF", "FFFFFF", "FFFFFFFF").
        switch hex.count {
        case 3: // For short 3-digit hex codes like "RGB".
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6: // For standard 6-digit hex codes like "RRGGBB".
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8: // For 8-digit hex codes with alpha like "AARRGGBB".
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default: // A fallback case for invalid hex codes.
            (a, r, g, b) = (255, 0, 0, 0) // Defaults to opaque black.
        }
        // Calls the default SwiftUI Color initializer with the parsed values.
        self.init(
            .sRGB, // Specifies the sRGB color space.
            red: Double(r) / 255,   // Converts the red component from 0-255 to 0.0-1.0.
            green: Double(g) / 255, // Converts the green component from 0-255 to 0.0-1.0.
            blue:  Double(b) / 255, // Converts the blue component from 0-255 to 0.0-1.0.
            opacity: Double(a) / 255 // Converts the opacity component from 0-255 to 0.0-1.0.
        )
    }
}

#Preview {
    LiquidEffectView {
        print("Hello, World!")
    }
}
