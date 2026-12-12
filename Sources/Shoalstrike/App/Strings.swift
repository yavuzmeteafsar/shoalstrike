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
    var resetConfirmMessage: String { s("Galibiyet, mağlubiyet ve rekor silinir. Bu işlem geri alınamaz.", "Wins, losses and your record will be erased. This can't be undone.") }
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
}
