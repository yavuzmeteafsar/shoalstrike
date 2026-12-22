import Foundation
#if canImport(FleetCore)
import FleetCore
#endif

enum Lang {
    case tr
    case en
}

struct Strings {
    let lang: Lang

    private func s(_ tr: String, _ en: String) -> String {
        lang == .tr ? tr : en
    }

    var appName: String { "Shoalstrike" }

    func percent(_ n: Int) -> String {
        lang == .tr ? "%\(n)" : "\(n)%"
    }
    var tagline: String { s("Adalar arasında deniz savaşı", "Naval battle among the shoals") }
    var play: String { s("Oyna", "Play") }
    var difficulty: String { s("Zorluk", "Difficulty") }
    var wins: String { s("Galibiyet", "Wins") }
    var losses: String { s("Mağlubiyet", "Losses") }
    var bestAccuracy: String { s("En iyi isabet", "Best accuracy") }

    func difficultyName(_ d: Difficulty) -> String {
        switch d {
        case .easy: return s("Kolay", "Easy")
        case .normal: return s("Normal", "Normal")
        case .hard: return s("Zor", "Hard")
        }
    }

    func shipName(_ k: ShipKind) -> String {
        switch k {
        case .carrier: return s("Amiral Gemisi", "Carrier")
        case .battleship: return s("Zırhlı", "Battleship")
        case .cruiser: return s("Kruvazör", "Cruiser")
        case .submarine: return s("Denizaltı", "Submarine")
        case .destroyer: return s("Muhrip", "Destroyer")
        }
    }

    var you: String { s("Sen", "You") }
    var enemy: String { s("Rakip", "Enemy") }

    func shipsLeft(_ n: Int) -> String {
        lang == .tr ? "\(n) gemi kaldı" : (n == 1 ? "1 ship left" : "\(n) ships left")
    }

    var deployTitle: String { s("FİLONU KONUŞLANDIR", "DEPLOY YOUR FLEET") }
    var deploySubtitle: String { s("Gemileri dilediğin gibi diz, hazır olunca başla.", "Arrange your ships, then start when you're ready.") }
    var ruleDrag: String { s("Taşımak için sürükle", "Drag to move") }
    var ruleRotate: String {
        Platform.isTouch ? s("Döndürmek için dokun", "Tap to rotate") : s("Döndürmek için tıkla", "Click to rotate")
    }
    var ruleNoTouch: String { s("Gemiler birbirine değemez", "Ships can't touch") }
    var ruleExtraShot: String { s("İsabet ettiren tekrar atar", "A hit earns another shot") }
    var shuffle: String { s("Karıştır", "Shuffle") }
    var ready: String { s("Hazırım", "Ready") }

    var statusPlace: String { s("Filonu yerleştir", "Place your fleet") }
    var statusYourTurn: String { s("Sıra sende", "Your turn") }
    var statusEnemyTurn: String { s("Rakip nişan alıyor", "Enemy is aiming") }
    var statusFinished: String { s("Maç bitti", "Match over") }

    var hit: String { s("İSABET", "HIT") }
    var miss: String { s("ISKA", "MISS") }

    func sunk(_ k: ShipKind) -> String {
        s("\(shipName(k).uppercased(with: Locale(identifier: "tr"))) BATTI", "\(shipName(k).uppercased()) SUNK")
    }

    var victory: String { s("ZAFER", "VICTORY") }
    var defeat: String { s("YENİLGİ", "DEFEAT") }
    var victorySubtitle: String { s("Rakip filo denizin dibini boyladı.", "The enemy fleet is resting on the seabed.") }
    var defeatSubtitle: String { s("Filon battı. Bir sonraki sefer senin.", "Your fleet went down. Next one's yours.") }
    var shots: String { s("Atış", "Shots") }
    var accuracy: String { s("İsabet oranı", "Accuracy") }
    var shipsLost: String { s("Kaybedilen gemi", "Ships lost") }
    var newRecord: String { s("Yeni rekor", "New record") }
    var playAgain: String { s("Tekrar oyna", "Play again") }
    var menu: String { s("Menü", "Menu") }
    var viewBoard: String { s("Tahtaya bak", "View board") }
    var backToResult: String { s("Sonuca dön", "Back to results") }

    var settings: String { s("Ayarlar", "Settings") }
    var language: String { s("Dil", "Language") }
    var appearance: String { s("Görünüm", "Appearance") }
    var appearanceSystem: String { s("Sistem", "System") }
    var appearanceLight: String { s("Açık", "Light") }
    var appearanceDark: String { s("Koyu", "Dark") }
    var systemLanguage: String { s("Sistem dili", "System language") }
    var sound: String { s("Ses efektleri", "Sound effects") }
    var ambience: String { s("Deniz ambiyansı", "Ocean ambience") }
    var audio: String { s("Ses", "Audio") }
    var volumes: String { s("Ses seviyeleri", "Volume levels") }

    func categoryName(_ c: SoundCategory) -> String {
        switch c {
        case .combat: return s("Savaş efektleri", "Battle effects")
        case .interface: return s("Arayüz sesleri", "Interface sounds")
        case .music: return s("Müzik", "Music")
        case .ambience: return s("Deniz ambiyansı", "Ocean ambience")
        }
    }
    var soundOn: String { s("Ses açık", "Sound on") }
    var soundOff: String { s("Ses kapalı", "Sound off") }
    var gameplay: String { s("Oyun", "Gameplay") }
    var statistics: String { s("İstatistikler", "Statistics") }
    var resetStats: String { s("İstatistikleri sıfırla", "Reset statistics") }
    var resetConfirmTitle: String { s("İstatistikler sıfırlansın mı?", "Reset statistics?") }
    var resetConfirmMessage: String { s("Tüm zorluklardaki galibiyet, mağlubiyet ve rekorlar silinir. Bu işlem geri alınamaz.", "Wins, losses and records for every difficulty will be erased. This can't be undone.") }
    var reset: String { s("Sıfırla", "Reset") }
    var cancel: String { s("Vazgeç", "Cancel") }
    var done: String { s("Bitti", "Done") }
    var about: String { s("Hakkında", "About") }
    var version: String { s("Sürüm", "Version") }
    var privacyPolicy: String { s("Gizlilik Politikası", "Privacy Policy") }
    var support: String { s("Destek", "Support") }
    var credits: String { s("Teşekkürler ve Lisanslar", "Credits and Licenses") }
    var creditsNote: String { s("Shoalstrike'ın kaynak kodu incelenebilir ama tüm hakları saklıdır. Shoalstrike adı ve logosu Yavuz Mete Afşar'a aittir.", "Shoalstrike's source code is available to read, but all rights are reserved. The Shoalstrike name and logo belong to Yavuz Mete Afşar.") }
    var newGame: String { s("Yeni Oyun", "New Game") }
    var game: String { s("Oyun", "Game") }
    var backToMenu: String { s("Menüye dön", "Back to menu") }

    var mode: String { s("Mod", "Mode") }
    func modeName(_ m: GameMode) -> String {
        switch m {
        case .solo: return s("Bilgisayara karşı", "vs Computer")
        case .duo: return s("İki kişi", "Two players")
        }
    }
    func player(_ index: Int) -> String {
        s("Oyuncu \(index + 1)", "Player \(index + 1)")
    }
    func statusPlacing(_ name: String) -> String {
        s("\(name) diziyor", "\(name) deploying")
    }
    func statusTurnOf(_ name: String) -> String {
        s("Sıra: \(name)", "\(name)'s turn")
    }
    var statusHandoff: String { s("Sıra değişiyor", "Switching turns") }
    func deployTitleFor(_ name: String) -> String {
        s("\(upper(name)) · FİLONU DİZ", "\(upper(name)) · DEPLOY")
    }
    func passDevice(to index: Int) -> String {
        s("Cihazı Oyuncu \(index + 1)'\(index == 0 ? "e" : "ye") ver.", "Pass the device to Player \(index + 1).")
    }
    var handoffPlacing: String { s("Filonu dizme sırası", "Time to deploy your fleet") }
    var handoffFiring: String { s("Ateş sırası", "Your turn to fire") }
    var handoffNoPeeking: String { s("Rakibin ekrana bakmasın. Hazır olunca başla.", "No peeking. Start when you're ready.") }
    var handoffStart: String { s("Hazırım", "I'm ready") }
    func winnerTitle(_ index: Int) -> String {
        s("OYUNCU \(index + 1) KAZANDI", "PLAYER \(index + 1) WINS")
    }
    var duoSubtitle: String { s("Rövanşa var mısınız?", "Up for a rematch?") }
    var haptics: String { s("Titreşim", "Haptics") }
    var howToPlay: String { s("Nasıl oynanır", "How to play") }
    var howToPlayNote: String { s("İpuçları bir sonraki maçın başında tekrar gösterilir.", "The tips will show again at the start of your next match.") }
    func statisticsFor(_ d: Difficulty) -> String {
        s("İstatistikler · \(difficultyName(d))", "Statistics · \(difficultyName(d))")
    }
    var tipCounterPrefix: String { s("İpucu", "Tip") }
    var tipDragTitle: String { s("Gemileri taşı", "Move your ships") }
    var tipDragBody: String { s("Bir gemiyi sürükleyerek tahtada istediğin yere götür.", "Drag a ship to put it anywhere on the board.") }
    var tipRotateTitle: String { s("Döndür", "Rotate") }
    var tipRotateBody: String {
        Platform.isTouch
            ? s("Bir gemiye dokunarak yatay ya da dikey çevir.", "Tap a ship to turn it horizontal or vertical.")
            : s("Bir gemiye tıklayarak yatay ya da dikey çevir.", "Click a ship to turn it horizontal or vertical.")
    }
    var tipShotTitle: String { s("İsabet = bir atış daha", "A hit = another shot") }
    var tipShotBody: String { s("İsabet ettirirsen tekrar atarsın. Iska sırayı rakibe geçirir.", "Hit a ship and you fire again. A miss passes the turn.") }
    var next: String { s("İleri", "Next") }
    var gotIt: String { s("Anladım", "Got it") }
    var skip: String { s("Geç", "Skip") }

    private func upper(_ text: String) -> String {
        text.uppercased(with: Locale(identifier: lang == .tr ? "tr" : "en"))
    }
}
