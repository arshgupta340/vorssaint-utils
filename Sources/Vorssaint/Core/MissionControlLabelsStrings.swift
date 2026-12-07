// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

struct MissionControlLabelsStrings {
    let title: String
    let hubDescription: String
    let enable: String
    let caption: String
    let stageManagerNote: String

    static func localized(_ language: AppLanguage) -> MissionControlLabelsStrings {
        switch language {
        case .enUS: return .init(
            title: "Mission Control Labels",
            hubDescription: "Names every window in Mission Control: a banner above each thumbnail shows the app icon, app name and window title.",
            enable: "Label windows in Mission Control",
            caption: "A banner above each window shows its app icon, app name and title. App Exposé stays as it is.",
            stageManagerNote: "Paused while Stage Manager is on.")
        case .ptBR: return .init(
            title: "Rótulos no Mission Control",
            hubDescription: "Identifica cada janela no Mission Control: um rótulo acima de cada miniatura mostra o ícone, o nome do app e o título da janela.",
            enable: "Rotular janelas no Mission Control",
            caption: "Um rótulo acima de cada janela mostra o ícone do app, o nome do app e o título. O App Exposé continua como está.",
            stageManagerNote: "Pausado enquanto o Organizador Visual estiver ativado.")
        case .tr: return .init(
            title: "Mission Control Etiketleri",
            hubDescription: "Mission Control’deki her pencereyi adlandırır: her küçük resmin üstündeki etiket uygulama simgesini, uygulama adını ve pencere başlığını gösterir.",
            enable: "Mission Control’de pencereleri etiketle",
            caption: "Her pencerenin üstündeki etiket uygulama simgesini, uygulama adını ve başlığı gösterir. App Exposé olduğu gibi kalır.",
            stageManagerNote: "Sahne Yöneticisi açıkken duraklatılır.")
        case .ru: return .init(
            title: "Подписи в Mission Control",
            hubDescription: "Подписывает каждое окно в Mission Control: над каждой миниатюрой — значок, название приложения и заголовок окна.",
            enable: "Подписывать окна в Mission Control",
            caption: "Над каждым окном показываются значок, название приложения и заголовок. App Exposé остаётся без изменений.",
            stageManagerNote: "Приостановлено, пока включён Постановщик.")
        case .es: return .init(
            title: "Etiquetas en Mission Control",
            hubDescription: "Identifica cada ventana en Mission Control: una etiqueta sobre cada miniatura muestra el icono, el nombre de la app y el título de la ventana.",
            enable: "Etiquetar ventanas en Mission Control",
            caption: "Una etiqueta sobre cada ventana muestra el icono de la app, su nombre y el título. App Exposé no cambia.",
            stageManagerNote: "En pausa mientras el Organizador Visual está activado.")
        case .sk: return .init(
            title: "Štítky v Mission Control",
            hubDescription: "Pomenuje každé okno v Mission Control: štítok nad každou miniatúrou ukazuje ikonu, názov apky a názov okna.",
            enable: "Označiť okná v Mission Control",
            caption: "Štítok nad každým oknom ukazuje ikonu apky, jej názov a názov okna. App Exposé ostáva bez zmeny.",
            stageManagerNote: "Pozastavené, kým je zapnutý Stage Manager.")
        case .de: return .init(
            title: "Beschriftungen in Mission Control",
            hubDescription: "Benennt jedes Fenster in Mission Control: Ein Banner über jeder Miniatur zeigt App-Symbol, App-Namen und Fenstertitel.",
            enable: "Fenster in Mission Control beschriften",
            caption: "Ein Banner über jedem Fenster zeigt App-Symbol, App-Namen und Titel. App Exposé bleibt unverändert.",
            stageManagerNote: "Pausiert, solange Stage Manager aktiviert ist.")
        case .fr: return .init(
            title: "Étiquettes dans Mission Control",
            hubDescription: "Nomme chaque fenêtre dans Mission Control : une étiquette au-dessus de chaque vignette affiche l’icône, le nom de l’app et le titre de la fenêtre.",
            enable: "Étiqueter les fenêtres dans Mission Control",
            caption: "Une étiquette au-dessus de chaque fenêtre affiche l’icône de l’app, son nom et le titre. App Exposé reste inchangé.",
            stageManagerNote: "En pause tant que Stage Manager est activé.")
        case .it: return .init(
            title: "Etichette in Mission Control",
            hubDescription: "Dà un nome a ogni finestra in Mission Control: un’etichetta sopra ogni miniatura mostra icona, nome dell’app e titolo della finestra.",
            enable: "Etichetta le finestre in Mission Control",
            caption: "Un’etichetta sopra ogni finestra mostra icona dell’app, nome e titolo. App Exposé resta com’è.",
            stageManagerNote: "In pausa mentre Stage Manager è attivo.")
        case .ja: return .init(
            title: "Mission Controlのラベル",
            hubDescription: "Mission Controlの各ウインドウに名前を表示します。各サムネールの上のバナーに、アプリのアイコン、アプリ名、ウインドウのタイトルが表示されます。",
            enable: "Mission Controlでウインドウにラベルを付ける",
            caption: "各ウインドウの上のバナーに、アプリのアイコン、アプリ名、タイトルを表示します。App Exposéは変わりません。",
            stageManagerNote: "ステージマネージャがオンの間は一時停止します。")
        case .ko: return .init(
            title: "Mission Control 레이블",
            hubDescription: "Mission Control의 모든 윈도우에 이름을 붙입니다. 각 미리보기 위의 배너에 앱 아이콘, 앱 이름, 윈도우 제목이 표시됩니다.",
            enable: "Mission Control에서 윈도우에 레이블 표시",
            caption: "각 윈도우 위의 배너에 앱 아이콘, 앱 이름, 제목이 표시됩니다. App Exposé는 그대로 유지됩니다.",
            stageManagerNote: "스테이지 매니저가 켜져 있는 동안 일시 정지됩니다.")
        case .uk: return .init(
            title: "Підписи в Mission Control",
            hubDescription: "Підписує кожне вікно в Mission Control: над кожною мініатюрою — значок, назва програми й заголовок вікна.",
            enable: "Підписувати вікна в Mission Control",
            caption: "Над кожним вікном показуються значок, назва програми й заголовок. App Exposé лишається без змін.",
            stageManagerNote: "Призупинено, поки ввімкнено Постановника.")
        case .zhHans: return .init(
            title: "调度中心标签",
            hubDescription: "为调度中心里的每个窗口标上名字：每个缩略图上方的横幅显示 App 图标、App 名称和窗口标题。",
            enable: "在调度中心为窗口加标签",
            caption: "每个窗口上方的横幅显示 App 图标、App 名称和标题。应用程序窗口保持不变。",
            stageManagerNote: "台前调度开启时暂停。")
        case .zhTW: return .init(
            title: "指揮中心標籤",
            hubDescription: "為指揮中心裡的每個視窗標上名稱：每個縮覽圖上方的橫幅會顯示 App 圖像、App 名稱和視窗標題。",
            enable: "在指揮中心為視窗加上標籤",
            caption: "每個視窗上方的橫幅會顯示 App 圖像、App 名稱和標題。App Exposé 保持不變。",
            stageManagerNote: "幕前調度開啟時暫停。")
        case .zhHK: return .init(
            title: "指揮中心標籤",
            hubDescription: "為指揮中心裡的每個視窗標上名稱：每個縮圖上方的橫額會顯示 App 圖示、App 名稱和視窗標題。",
            enable: "在指揮中心為視窗加上標籤",
            caption: "每個視窗上方的橫額會顯示 App 圖示、App 名稱和標題。App Exposé 保持不變。",
            stageManagerNote: "幕前調度開啟時暫停。")
        }
    }
}
