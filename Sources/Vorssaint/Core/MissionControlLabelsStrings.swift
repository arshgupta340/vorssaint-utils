// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

struct MissionControlLabelsStrings {
    let title: String
    let hubDescription: String
    let enable: String
    let caption: String
    let stageManagerNote: String
    let closeButton: String
    let closeButtonCaption: String
    /// The close button's accessibility label.
    let closeWindow: String

    static func localized(_ language: AppLanguage) -> MissionControlLabelsStrings {
        switch language {
        case .enUS: return .init(
            title: "Mission Control Labels",
            hubDescription: "Names every window in Mission Control with a banner across the top of its thumbnail: app icon, app name and window title. A red ✕ in the banner closes the window.",
            enable: "Label windows in Mission Control",
            caption: "A banner across the top of each window shows its app icon, app name and title. App Exposé stays as it is.",
            stageManagerNote: "Paused while Stage Manager is on.",
            closeButton: "Close button in the banner",
            closeButtonCaption: "Point at a window to show a red ✕ at the left of its banner. Clicking it closes that window, like the window’s own close button.",
            closeWindow: "Close Window")
        case .ptBR: return .init(
            title: "Rótulos no Mission Control",
            hubDescription: "Identifica cada janela no Mission Control com um rótulo no topo da miniatura: ícone, nome do app e título da janela. Um ✕ vermelho no rótulo fecha a janela.",
            enable: "Rotular janelas no Mission Control",
            caption: "Um rótulo no topo de cada janela mostra o ícone do app, o nome do app e o título. O App Exposé continua como está.",
            stageManagerNote: "Pausado enquanto o Organizador Visual estiver ativado.",
            closeButton: "Botão de fechar no rótulo",
            closeButtonCaption: "Aponte para uma janela para mostrar um ✕ vermelho à esquerda do rótulo. Clicar nele fecha a janela, como o próprio botão de fechar dela.",
            closeWindow: "Fechar janela")
        case .tr: return .init(
            title: "Mission Control Etiketleri",
            hubDescription: "Mission Control’deki her pencereyi küçük resminin üstündeki bir etiketle adlandırır: uygulama simgesi, uygulama adı ve pencere başlığı. Etiketteki kırmızı ✕ pencereyi kapatır.",
            enable: "Mission Control’de pencereleri etiketle",
            caption: "Her pencerenin üst kısmındaki etiket uygulama simgesini, uygulama adını ve başlığı gösterir. App Exposé olduğu gibi kalır.",
            stageManagerNote: "Sahne Yöneticisi açıkken duraklatılır.",
            closeButton: "Etikette kapatma düğmesi",
            closeButtonCaption: "Bir pencerenin üzerine gelince etiketinin solunda kırmızı bir ✕ görünür. Tıklamak pencereyi kendi kapatma düğmesi gibi kapatır.",
            closeWindow: "Pencereyi kapat")
        case .ru: return .init(
            title: "Подписи в Mission Control",
            hubDescription: "Подписывает каждое окно в Mission Control полосой вверху миниатюры: значок, название приложения и заголовок окна. Красный ✕ на подписи закрывает окно.",
            enable: "Подписывать окна в Mission Control",
            caption: "Полоса вверху каждого окна показывает значок, название приложения и заголовок. App Exposé остаётся без изменений.",
            stageManagerNote: "Приостановлено, пока включён Постановщик.",
            closeButton: "Кнопка закрытия на подписи",
            closeButtonCaption: "Наведите указатель на окно, чтобы слева на подписи появился красный ✕. Нажатие закрывает окно, как его собственная кнопка закрытия.",
            closeWindow: "Закрыть окно")
        case .es: return .init(
            title: "Etiquetas en Mission Control",
            hubDescription: "Identifica cada ventana en Mission Control con una etiqueta en la parte superior de su miniatura: icono, nombre de la app y título de la ventana. Una ✕ roja en la etiqueta cierra la ventana.",
            enable: "Etiquetar ventanas en Mission Control",
            caption: "Una etiqueta en la parte superior de cada ventana muestra el icono de la app, su nombre y el título. App Exposé no cambia.",
            stageManagerNote: "En pausa mientras el Organizador Visual está activado.",
            closeButton: "Botón de cerrar en la etiqueta",
            closeButtonCaption: "Apunta a una ventana para mostrar una ✕ roja a la izquierda de su etiqueta. Al hacer clic, se cierra la ventana, como con su propio botón de cerrar.",
            closeWindow: "Cerrar ventana")
        case .sk: return .init(
            title: "Štítky v Mission Control",
            hubDescription: "Pomenuje každé okno v Mission Control štítkom v hornej časti miniatúry: ikona, názov apky a názov okna. Červené ✕ na štítku okno zatvorí.",
            enable: "Označiť okná v Mission Control",
            caption: "Štítok v hornej časti každého okna ukazuje ikonu apky, jej názov a názov okna. App Exposé ostáva bez zmeny.",
            stageManagerNote: "Pozastavené, kým je zapnutý Stage Manager.",
            closeButton: "Tlačidlo zatvorenia na štítku",
            closeButtonCaption: "Ukázaním na okno sa vľavo na jeho štítku zobrazí červené ✕. Kliknutím okno zatvoríte rovnako ako jeho vlastným tlačidlom zatvorenia.",
            closeWindow: "Zatvoriť okno")
        case .de: return .init(
            title: "Beschriftungen in Mission Control",
            hubDescription: "Benennt jedes Fenster in Mission Control mit einem Banner oben auf der Miniatur: App-Symbol, App-Name und Fenstertitel. Ein rotes ✕ im Banner schließt das Fenster.",
            enable: "Fenster in Mission Control beschriften",
            caption: "Ein Banner oben auf jedem Fenster zeigt App-Symbol, App-Namen und Titel. App Exposé bleibt unverändert.",
            stageManagerNote: "Pausiert, solange Stage Manager aktiviert ist.",
            closeButton: "Schließen-Taste im Banner",
            closeButtonCaption: "Zeige auf ein Fenster, um links im Banner ein rotes ✕ einzublenden. Ein Klick darauf schließt das Fenster wie seine eigene Schließen-Taste.",
            closeWindow: "Fenster schließen")
        case .fr: return .init(
            title: "Étiquettes dans Mission Control",
            hubDescription: "Nomme chaque fenêtre dans Mission Control avec une étiquette en haut de sa vignette : icône, nom de l’app et titre de la fenêtre. Un ✕ rouge dans l’étiquette ferme la fenêtre.",
            enable: "Étiqueter les fenêtres dans Mission Control",
            caption: "Une étiquette en haut de chaque fenêtre affiche l’icône de l’app, son nom et le titre. App Exposé reste inchangé.",
            stageManagerNote: "En pause tant que Stage Manager est activé.",
            closeButton: "Bouton de fermeture dans l’étiquette",
            closeButtonCaption: "Pointez une fenêtre pour afficher un ✕ rouge à gauche de son étiquette. Un clic dessus ferme la fenêtre, comme son propre bouton de fermeture.",
            closeWindow: "Fermer la fenêtre")
        case .it: return .init(
            title: "Etichette in Mission Control",
            hubDescription: "Dà un nome a ogni finestra in Mission Control con un’etichetta in cima alla miniatura: icona, nome dell’app e titolo della finestra. Una ✕ rossa nell’etichetta chiude la finestra.",
            enable: "Etichetta le finestre in Mission Control",
            caption: "Un’etichetta in cima a ogni finestra mostra icona dell’app, nome e titolo. App Exposé resta com’è.",
            stageManagerNote: "In pausa mentre Stage Manager è attivo.",
            closeButton: "Pulsante di chiusura nell’etichetta",
            closeButtonCaption: "Punta una finestra per mostrare una ✕ rossa a sinistra della sua etichetta. Facendo clic la finestra si chiude, come con il suo pulsante di chiusura.",
            closeWindow: "Chiudi finestra")
        case .ja: return .init(
            title: "Mission Controlのラベル",
            hubDescription: "Mission Controlの各ウインドウのサムネール上部にバナーを表示し、アプリのアイコン、アプリ名、ウインドウのタイトルで名前を付けます。バナーの赤い✕でウインドウを閉じられます。",
            enable: "Mission Controlでウインドウにラベルを付ける",
            caption: "各ウインドウの上部のバナーに、アプリのアイコン、アプリ名、タイトルを表示します。App Exposéは変わりません。",
            stageManagerNote: "ステージマネージャがオンの間は一時停止します。",
            closeButton: "バナーのクローズボタン",
            closeButtonCaption: "ウインドウにポインタを合わせると、バナーの左端に赤い✕が表示されます。クリックすると、そのウインドウ自身のクローズボタンと同じように閉じます。",
            closeWindow: "ウインドウを閉じる")
        case .ko: return .init(
            title: "Mission Control 레이블",
            hubDescription: "Mission Control의 모든 윈도우 미리보기 상단에 배너를 표시해 앱 아이콘, 앱 이름, 윈도우 제목으로 이름을 붙입니다. 배너의 빨간색 ✕로 윈도우를 닫을 수 있습니다.",
            enable: "Mission Control에서 윈도우에 레이블 표시",
            caption: "각 윈도우 상단의 배너에 앱 아이콘, 앱 이름, 제목이 표시됩니다. App Exposé는 그대로 유지됩니다.",
            stageManagerNote: "스테이지 매니저가 켜져 있는 동안 일시 정지됩니다.",
            closeButton: "배너의 닫기 버튼",
            closeButtonCaption: "윈도우를 가리키면 배너 왼쪽에 빨간색 ✕가 표시됩니다. 클릭하면 윈도우 자체의 닫기 버튼처럼 해당 윈도우가 닫힙니다.",
            closeWindow: "윈도우 닫기")
        case .uk: return .init(
            title: "Підписи в Mission Control",
            hubDescription: "Підписує кожне вікно в Mission Control смугою вгорі мініатюри: значок, назва програми й заголовок вікна. Червоний ✕ на підписі закриває вікно.",
            enable: "Підписувати вікна в Mission Control",
            caption: "Смуга вгорі кожного вікна показує значок, назву програми й заголовок. App Exposé лишається без змін.",
            stageManagerNote: "Призупинено, поки ввімкнено Постановника.",
            closeButton: "Кнопка закриття на підписі",
            closeButtonCaption: "Наведіть вказівник на вікно, щоб ліворуч на підписі з’явився червоний ✕. Натискання закриває вікно, як його власна кнопка закриття.",
            closeWindow: "Закрити вікно")
        case .zhHans: return .init(
            title: "调度中心标签",
            hubDescription: "在调度中心里每个窗口缩略图的顶部显示横幅，标出 App 图标、App 名称和窗口标题。点按横幅上的红色 ✕ 即可关闭窗口。",
            enable: "在调度中心为窗口加标签",
            caption: "每个窗口顶部的横幅显示 App 图标、App 名称和标题。应用程序窗口保持不变。",
            stageManagerNote: "台前调度开启时暂停。",
            closeButton: "横幅上的关闭按钮",
            closeButtonCaption: "指向窗口时，横幅左侧会出现红色 ✕。点按它会关闭该窗口，就像窗口自己的关闭按钮一样。",
            closeWindow: "关闭窗口")
        case .zhTW: return .init(
            title: "指揮中心標籤",
            hubDescription: "在指揮中心裡每個視窗縮覽圖的頂端顯示橫幅，標出 App 圖像、App 名稱和視窗標題。按一下橫幅上的紅色 ✕ 即可關閉視窗。",
            enable: "在指揮中心為視窗加上標籤",
            caption: "每個視窗頂端的橫幅會顯示 App 圖像、App 名稱和標題。App Exposé 保持不變。",
            stageManagerNote: "幕前調度開啟時暫停。",
            closeButton: "橫幅上的關閉按鈕",
            closeButtonCaption: "指向視窗時，橫幅左側會出現紅色 ✕。按一下即可關閉該視窗，就像視窗本身的關閉按鈕。",
            closeWindow: "關閉視窗")
        case .zhHK: return .init(
            title: "指揮中心標籤",
            hubDescription: "在指揮中心裡每個視窗縮圖的頂部顯示橫額，標出 App 圖示、App 名稱和視窗標題。按一下橫額上的紅色 ✕ 即可關閉視窗。",
            enable: "在指揮中心為視窗加上標籤",
            caption: "每個視窗頂部的橫額會顯示 App 圖示、App 名稱和標題。App Exposé 保持不變。",
            stageManagerNote: "幕前調度開啟時暫停。",
            closeButton: "橫額上的關閉按鈕",
            closeButtonCaption: "指向視窗時，橫額左側會出現紅色 ✕。按一下即可關閉該視窗，就像視窗本身的關閉按鈕。",
            closeWindow: "關閉視窗")
        }
    }
}
