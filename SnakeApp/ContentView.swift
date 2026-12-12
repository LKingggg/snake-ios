import SwiftUI

struct Point: Equatable, Hashable {
    var x: Int
    var y: Int
}

enum Direction {
    case up, down, left, right
    var delta: Point {
        switch self {
        case .up: return Point(x: 0, y: -1)
        case .down: return Point(x: 0, y: 1)
        case .left: return Point(x: -1, y: 0)
        case .right: return Point(x: 1, y: 0)
        }
    }
    var opposite: Direction {
        switch self {
        case .up: return .down
        case .down: return .up
        case .left: return .right
        case .right: return .left
        }
    }
}

struct ContentView: View {
    let cols = 20
    let rows = 24

    @State private var snake: [Point] = [Point(x: 10, y: 12), Point(x: 9, y: 12), Point(x: 8, y: 12)]
    @State private var direction: Direction = .right
    @State private var pendingDirection: Direction = .right
    @State private var food = Point(x: 15, y: 12)
    @State private var score = 0
    @State private var best = UserDefaults.standard.integer(forKey: "bestScore")
    @State private var isRunning = false
    @State private var isGameOver = false
    @State private var speed: Double = 0.18

    let timer = Timer.publish(every: 0.05, on: .main, in: .common).autoconnect()
    @State private var lastMove = Date()

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.09, blue: 0.13).ignoresSafeArea()
            VStack(spacing: 14) {
                HStack {
                    VStack(alignment: .leading) {
                        Text("贪吃蛇").font(.largeTitle.bold()).foregroundColor(.white)
                        Text("滑动屏幕或点方向键移动").font(.caption).foregroundColor(.gray)
                    }
                    Spacer()
                    VStack(alignment: .trailing) {
                        Text("得分 \(score)").font(.title3.bold()).foregroundColor(.green)
                        Text("最高 \(best)").font(.caption).foregroundColor(.gray)
                    }
                }
                .padding(.horizontal)

                GeometryReader { geo in
                    let cell = min(geo.size.width / CGFloat(cols), geo.size.height / CGFloat(rows))
                    let boardW = cell * CGFloat(cols)
                    let boardH = cell * CGFloat(rows)
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color(red: 0.11, green: 0.14, blue: 0.20))
                            .frame(width: boardW, height: boardH)
                        // food
                        Circle()
                            .fill(Color.red)
                            .frame(width: cell * 0.8, height: cell * 0.8)
                            .position(x: (CGFloat(food.x) + 0.5) * cell, y: (CGFloat(food.y) + 0.5) * cell)
                        // snake
                        ForEach(Array(snake.enumerated()), id: \.offset) { index, seg in
                            RoundedRectangle(cornerRadius: cell * 0.25)
                                .fill(index == 0 ? Color.green : Color.green.opacity(0.65))
                                .frame(width: cell * 0.92, height: cell * 0.92)
                                .position(x: (CGFloat(seg.x) + 0.5) * cell, y: (CGFloat(seg.y) + 0.5) * cell)
                        }
                        if isGameOver {
                            VStack(spacing: 10) {
                                Text("游戏结束").font(.title.bold()).foregroundColor(.white)
                                Text("得分 \(score)").foregroundColor(.green)
                                Button("再来一局") { reset(); isRunning = true }
                                    .padding(.horizontal, 24).padding(.vertical, 10)
                                    .background(Color.green).foregroundColor(.black)
                                    .cornerRadius(10).font(.headline)
                            }
                            .padding(24)
                            .background(Color.black.opacity(0.75))
                            .cornerRadius(16)
                        } else if !isRunning {
                            Button(score == 0 ? "开始游戏" : "继续") { isRunning = true }
                                .padding(.horizontal, 28).padding(.vertical, 12)
                                .background(Color.green).foregroundColor(.black)
                                .cornerRadius(12).font(.headline)
                        }
                    }
                    .frame(width: boardW, height: boardH)
                    .position(x: geo.size.width / 2, y: geo.size.height / 2)
                }
                .gesture(
                    DragGesture(minimumDistance: 24).onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        if abs(dx) > abs(dy) {
                            setDirection(dx > 0 ? .right : .left)
                        } else {
                            setDirection(dy > 0 ? .down : .up)
                        }
                    }
                )

                // direction pad
                VStack(spacing: 8) {
                    padButton("chevron.up") { setDirection(.up) }
                    HStack(spacing: 56) {
                        padButton("chevron.left") { setDirection(.left) }
                        padButton("chevron.right") { setDirection(.right) }
                    }
                    padButton("chevron.down") { setDirection(.down) }
                }
                .padding(.bottom, 8)

                HStack(spacing: 16) {
                    Button(isRunning ? "暂停" : "开始") {
                        if isGameOver { reset() }
                        isRunning.toggle()
                    }
                    Button("重开") { reset(); isRunning = true }
                }
                .font(.headline)
                .foregroundColor(.green)
                .padding(.bottom, 12)
            }
        }
        .onReceive(timer) { _ in
            guard isRunning, !isGameOver else { return }
            if Date().timeIntervalSince(lastMove) >= speed {
                lastMove = Date()
                step()
            }
        }
    }

    func padButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.title2.bold())
                .foregroundColor(.white)
                .frame(width: 58, height: 44)
                .background(Color.white.opacity(0.12))
                .cornerRadius(12)
        }
    }

    func setDirection(_ d: Direction) {
        if d != direction.opposite { pendingDirection = d }
        if !isRunning && !isGameOver { isRunning = true }
    }

    func reset() {
        snake = [Point(x: 10, y: 12), Point(x: 9, y: 12), Point(x: 8, y: 12)]
        direction = .right
        pendingDirection = .right
        score = 0
        speed = 0.18
        isGameOver = false
        placeFood()
    }

    func placeFood() {
        while true {
            let p = Point(x: Int.random(in: 0..<cols), y: Int.random(in: 0..<rows))
            if !snake.contains(p) { food = p; return }
        }
    }

    func step() {
        direction = pendingDirection
        let head = snake[0]
        let newHead = Point(x: head.x + direction.delta.x, y: head.y + direction.delta.y)
        if newHead.x < 0 || newHead.x >= cols || newHead.y < 0 || newHead.y >= rows || snake.contains(newHead) {
            isGameOver = true
            isRunning = false
            if score > best {
                best = score
                UserDefaults.standard.set(best, forKey: "bestScore")
            }
            return
        }
        snake.insert(newHead, at: 0)
        if newHead == food {
            score += 10
            speed = max(0.07, speed - 0.004)
            placeFood()
        } else {
            snake.removeLast()
        }
    }
}
