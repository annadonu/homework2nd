import Foundation
protocol BoardProtocol {
    var size: Int { get }
    var cells: [Cell] { get set }
    func index(row: Int, col: Int) -> Int
    func cellAt(row: Int, col: Int) -> Cell
    mutating func setCell(atRow row: Int, col: Int, to cell: Cell)
    func availableMoves() -> [Move]
}

enum Cell: String {
    case empty = " "
    case x = "X"
    case o = "O"
}

enum PlayerType {
    case human
    case computer
}

enum GameResult {
    case win(Cell)
    case draw
    case ongoing
}

struct Move: Equatable {
    let row: Int
    let col: Int
}

struct Player {
    let id: Int
    let symbol: Cell
    let type: PlayerType
}

struct Board: BoardProtocol {
    let size: Int
    var cells: [Cell]

    init(size: Int) {
        self.size = size
        self.cells = Array(repeating: .empty, count: size * size)
    }

    func index(row: Int, col: Int) -> Int { return row * size + col }

    func cellAt(row: Int, col: Int) -> Cell { return cells[index(row: row, col: col)] }

    mutating func setCell(atRow row: Int, col: Int, to cell: Cell) {
        cells[index(row: row, col: col)] = cell
    }

    func availableMoves() -> [Move] {
        var moves = [Move]()
        for r in 0..<size { for c in 0..<size { if cellAt(row: r, col: c) == .empty { moves.append(Move(row: r, col: c)) } } }
        return moves
    }
}

class Rules {
    static func checkResult(board: Board) -> GameResult {
        let n = board.size

        for i in 0..<n {
            let rowCells = (0..<n).map { board.cellAt(row: i, col: $0) }
            if let winner = lineWinner(cells: rowCells) { return .win(winner) }

            let colCells = (0..<n).map { board.cellAt(row: $0, col: i) }
            if let winner = lineWinner(cells: colCells) { return .win(winner) }
        }

        let mainDiag = (0..<n).map { board.cellAt(row: $0, col: $0) }
        if let winner = lineWinner(cells: mainDiag) { return .win(winner) }

        let antiDiag = (0..<n).map { board.cellAt(row: $0, col: n - 1 - $0) }
        if let winner = lineWinner(cells: antiDiag) { return .win(winner) }

        if !board.cells.contains(.empty) { return .draw }

        return .ongoing
    }

    private static func lineWinner(cells: [Cell]) -> Cell? {
        guard let first = cells.first, first != .empty else { return nil }
        for c in cells { if c != first { return nil } }
        return first
    }
}

class Renderer {
    static func render(board: Board, lastMove: Move?) {
        let n = board.size

        // Заголовок колонок
        print("\n   ", terminator: "")
        for c in 0..<n { print(" \(c+1) ", terminator: "") }
        print("\n  " + String(repeating: "───", count: n))

        for r in 0..<n {
            print(String(format: "%2d", r + 1), terminator: "")
            for c in 0..<n {
                let sym = board.cellAt(row: r, col: c).rawValue
                print("| \(sym)", terminator: "")
            }
            print("|")

            if r < n - 1 {
                print("  " + String(repeating: "───", count: n))
            } else {
                print("  " + String(repeating: "───", count: n))
            }
        }

        if let lm = lastMove {
            print("\nПоследний ход: row=\(lm.row + 1), col=\(lm.col + 1)")
        }
        print()
    }
}

class AIPlayer {
    let symbol: Cell
    let opponent: Cell
    let boardSize: Int
    let fullSearch: Bool
    let maxDepth: Int

    init(symbol: Cell, boardSize: Int) {
        self.symbol = symbol
        self.opponent = (symbol == .x) ? .o : .x
        self.boardSize = boardSize
        self.fullSearch = boardSize <= 4
        self.maxDepth = boardSize <= 4 ? 1000 : 6
    }

    func chooseMove(board: Board) -> Move {
        if let w = findImmediateWinningMove(board: board, player: symbol) { return w }
        if let b = findImmediateWinningMove(board: board, player: opponent) { return b }
        if fullSearch {
            let (_, move) = minimax(board: board, depth: 0, alpha: Int.min, beta: Int.max, maximizing: true)
            if let m = move { return m }
        }
        if board.size % 2 == 1 {
            let center = board.size / 2
            if board.cellAt(row: center, col: center) == .empty { return Move(row: center, col: center) }
        }
        var best: Move? = nil
        var bestScore = Int.min
        for m in board.availableMoves() {
            var b = board
            b.setCell(atRow: m.row, col: m.col, to: symbol)
            let s = heuristicScore(board: b)
            if s > bestScore { bestScore = s; best = m }
        }
        return best ?? board.availableMoves().first!
    }

    private func findImmediateWinningMove(board: Board, player: Cell) -> Move? {
        for m in board.availableMoves() {
            var b = board
            b.setCell(atRow: m.row, col: m.col, to: player)
            let res = Rules.checkResult(board: b)
            if case .win(let sym) = res, sym == player { return m }
        }
        return nil
    }

    private func minimax(board: Board, depth: Int, alpha: Int, beta: Int, maximizing: Bool) -> (Int, Move?) {
        var alpha = alpha
        var beta = beta
        let res = Rules.checkResult(board: board)
        switch res {
        case .win(let sym):
            if sym == symbol { return (1000 - depth, nil) }
            else { return (-1000 + depth, nil) }
        case .draw:
            return (0, nil)
        case .ongoing:
            break
        }
        if depth >= maxDepth { return (heuristicScore(board: board), nil) }

        var bestMove: Move? = nil
        if maximizing {
            var value = Int.min
            for m in board.availableMoves() {
                var b = board
                b.setCell(atRow: m.row, col: m.col, to: symbol)
                let (s, _) = minimax(board: b, depth: depth + 1, alpha: alpha, beta: beta, maximizing: false)
                if s > value { value = s; bestMove = m }
                alpha = max(alpha, value)
                if alpha >= beta { break }
            }
            return (value, bestMove)
        } else {
            var value = Int.max
            for m in board.availableMoves() {
                var b = board
                b.setCell(atRow: m.row, col: m.col, to: opponent)
                let (s, _) = minimax(board: b, depth: depth + 1, alpha: alpha, beta: beta, maximizing: true)
                if s < value { value = s; bestMove = m }
                beta = min(beta, value)
                if alpha >= beta { break }
            }
            return (value, bestMove)
        }
    }

    private func heuristicScore(board: Board) -> Int {
        var score = 0
        let n = board.size
        func evalLine(_ cells: [Cell]) -> Int {
            var my = 0, opp = 0
            for c in cells { if c == symbol { my += 1 } else if c == opponent { opp += 1 } }
            if my > 0 && opp > 0 { return 0 }
            if my == 0 && opp == 0 { return 1 }
            if my > 0 { return Int(pow(10.0, Double(my - 1))) }
            return -Int(pow(10.0, Double(opp - 1)))
        }
        for i in 0..<n {
            score += evalLine((0..<n).map { board.cellAt(row: i, col: $0) })
            score += evalLine((0..<n).map { board.cellAt(row: $0, col: i) })
        }
        score += evalLine((0..<n).map { board.cellAt(row: $0, col: $0) })
        score += evalLine((0..<n).map { board.cellAt(row: $0, col: n - 1 - $0) })
        return score
    }
}

class TicTacToe {
    private var board: Board
    private var player1: Player
    private var player2: Player
    private var startingPlayer: Player
    private var current: Player
    private var ai: AIPlayer? = nil

    private var lastMove: Move? = nil
    private var moveHistory: [(Move, Cell)] = []

    private var scoreX: Int = 0
    private var scoreO: Int = 0
    private var draws: Int = 0

    var inputProvider: (() -> String?)? = nil

    init(size: Int, vsComputer: Bool, humanIsFirst: Bool) {
        board = Board(size: size)
        if vsComputer {
            if humanIsFirst {
                player1 = Player(id: 1, symbol: .x, type: .human)
                player2 = Player(id: 2, symbol: .o, type: .computer)
            } else {
                player1 = Player(id: 1, symbol: .x, type: .computer)
                player2 = Player(id: 2, symbol: .o, type: .human)
            }
        } else {
            player1 = Player(id: 1, symbol: .x, type: .human)
            player2 = Player(id: 2, symbol: .o, type: .human)
        }

        startingPlayer = player1
        current = startingPlayer

        // Создаём AI для того игрока, который является компьютером (если есть)
        if player1.type == .computer {
            ai = AIPlayer(symbol: player1.symbol, boardSize: size)
        } else if player2.type == .computer {
            ai = AIPlayer(symbol: player2.symbol, boardSize: size)
        }
    }

    func start() {
        var running = true
        while running {
            playOneMatch()
            printScores()
            running = askPlayAgain()
            if running {
                resetBoard()
            }
        }
        print("Спасибо, что играли!")
    }

    private func playOneMatch() {
        board = Board(size: board.size)
        moveHistory.removeAll()
        lastMove = nil
        current = startingPlayer

        gameLoop: while true {
            Renderer.render(board: board, lastMove: lastMove)
            print("Счёт — X: \(scoreX)  O: \(scoreO)  ничьи: \(draws)")
            print("Ход игрока \(current.id) (\(current.symbol.rawValue)). Команды: 'row col', 'u' (undo), 'q' (quit)")

            if current.type == .human {
                guard let proceed = humanTurn() else { break gameLoop }
                if !proceed { break gameLoop }
            } else {
                computerTurn()
            }

            let res = Rules.checkResult(board: board)
            switch res {
            case .win(let sym):
                Renderer.render(board: board, lastMove: lastMove)
                announceWinner(symbol: sym)
                return
            case .draw:
                Renderer.render(board: board, lastMove: lastMove)
                print("Ничья!")
                draws += 1
                return
            case .ongoing:
                current = (current.id == player1.id) ? player2 : player1
            }
        }
    }

    private func humanTurn() -> Bool? {
        while true {
            print("Введите ход или команду:", terminator: " ")
            let line = inputProvider?() ?? readLine()
            guard let input = line?.trimmingCharacters(in: .whitespacesAndNewlines), !input.isEmpty else { continue }
            if input.lowercased() == "q" { return false }
            if input.lowercased() == "u" {
                if undo() { return true } else { print("Нечего отменять"); continue }
            }
            let parts = input.split(separator: " ")
            if parts.count != 2 { print("Неверный формат. Пример: 1 1"); continue }
            if let r = Int(parts[0]), let c = Int(parts[1]) {
                let row = r - 1, col = c - 1
                if row < 0 || row >= board.size || col < 0 || col >= board.size { print("Координаты вне диапазона"); continue }
                if board.cellAt(row: row, col: col) != .empty { print("Клетка занята"); continue }
                makeMove(Move(row: row, col: col), symbol: current.symbol)
                return true
            } else { print("Неверные числа"); continue }
        }
    }

    private func computerTurn() {
        guard let ai = ai else { return }
        print("Компьютер думает...")
        let move = ai.chooseMove(board: board)
        makeMove(move, symbol: current.symbol)
        print("Компьютер ходит: \(move.row + 1) \(move.col + 1)")
    }

    private func makeMove(_ move: Move, symbol: Cell) {
        board.setCell(atRow: move.row, col: move.col, to: symbol)
        lastMove = move
        moveHistory.append((move, symbol))
    }

    private func undo() -> Bool {
        guard let last = moveHistory.popLast() else { return false }
        board.setCell(atRow: last.0.row, col: last.0.col, to: .empty)
        lastMove = moveHistory.last?.0
        current = (player1.symbol == last.1) ? player1 : player2
        return true
    }

    private func announceWinner(symbol: Cell) {
        let winnerId = (player1.symbol == symbol) ? player1.id : player2.id
        print("Игрок \(winnerId) (\(symbol.rawValue)) победил!")
        if symbol == .x { scoreX += 1 } else { scoreO += 1 }
    }

    private func printScores() {
        print(" === Счёт ===")
        print("X: \(scoreX)  O: \(scoreO)  ничьи: \(draws) ")
    }

    private func askPlayAgain() -> Bool {
        while true {
            print("Хотите сыграть ещё? (y/n)")
            if let ans = readLine()?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() {
                if ans == "y" { return true }
                if ans == "n" { return false }
            }
            print("Введите 'y' или 'n'")
        }
    }

    private func resetBoard() {
        board = Board(size: board.size)
        moveHistory.removeAll()
        lastMove = nil
        current = startingPlayer
    }
}
func askIntInRange(prompt: String, min: Int, max: Int) -> Int {
    while true {
        print(prompt)
        if let line = readLine(), let v = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)), v >= min, v <= max { return v }
        print("Введите целое число от \(min) до \(max)")
    }
}

func main() {
    print("=== Крестики-Нолики (консоль) — чёрно-белая версия ===")
    let size = askIntInRange(prompt: "Выберите размер поля n (3-6):", min: 3, max: 6)

    print("Выберите режим игры:")
    print("1) Человек vs Человек")
    print("2) Человек vs Компьютер")
    var vsComputer = false
    while true {
        if let line = readLine(), let choice = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)) {
            if choice == 1 { vsComputer = false; break }
            if choice == 2 { vsComputer = true; break }
        }
        print("Введите 1 или 2")
    }

    var humanFirst = true
    if vsComputer {
        print("Кто ходит первым? 1) Человек 2) Компьютер")
        while true {
            if let line = readLine(), let choice = Int(line.trimmingCharacters(in: .whitespacesAndNewlines)) {
                if choice == 1 { humanFirst = true; break }
                if choice == 2 { humanFirst = false; break }
            }
            print("Введите 1 или 2")
        }
    }

    let game = TicTacToe(size: size, vsComputer: vsComputer, humanIsFirst: humanFirst)
    game.start()
}

main()
