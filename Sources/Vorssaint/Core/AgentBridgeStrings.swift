// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The words of the AI app connection: its switch in the Command Bar page and
/// the prompts it shows before an app, or a hard-to-undo action, goes ahead.
struct AgentBridgeStrings {
    let sectionTitle: String
    let toggle: String
    let caption: String
    let setupCaption: String
    let copySetupButton: String
    let allowedAppsTitle: String
    let allowedAppsEmpty: String
    /// %@: the app asking, for example "Claude".
    let clientPromptTitleFormat: String
    let clientPromptMessage: String
    /// %1$@: the app asking; %2$@: the action's name.
    let actionPromptTitleFormat: String
    /// Shown when the action has no confirmation sentence of its own.
    let actionPromptMessage: String
    let allowButton: String
    let denyButton: String
}

extension FeatureStrings {
    static func agentBridge(_ language: AppLanguage) -> AgentBridgeStrings {
        switch language {
        case .enUS: return .enUS
        case .ptBR: return .ptBR
        case .tr: return .tr
        case .ru: return .ru
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ja: return .ja
        case .ko: return .ko
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        case .uk: return .uk
        }
    }
}

extension AgentBridgeStrings {
    static let enUS = AgentBridgeStrings(
        sectionTitle: "AI apps",
        toggle: "Let AI apps run actions",
        caption: "Claude and other MCP apps can list the bar’s actions and run them. Each app asks you once, and anything hard to undo asks every time. Window titles, the clipboard, selected text and files are never shared.",
        setupCaption: "To connect an app, add Vorssaint to it as an MCP server. The button copies the entry Claude Desktop and Claude Code expect.",
        copySetupButton: "Copy MCP setup",
        allowedAppsTitle: "Allowed apps",
        allowedAppsEmpty: "No app has asked yet.",
        clientPromptTitleFormat: "Allow “%@” to use Vorssaint?",
        clientPromptMessage: "It will be able to list the Command Bar’s actions and run them. Vorssaint still asks you before anything hard to undo. You can change this in Settings → Command Bar.",
        actionPromptTitleFormat: "“%1$@” wants to run “%2$@”",
        actionPromptMessage: "Vorssaint asks first because this is hard to undo.",
        allowButton: "Allow",
        denyButton: "Don’t Allow"
    )

    static let ptBR = AgentBridgeStrings(
        sectionTitle: "Apps de IA",
        toggle: "Permitir que apps de IA executem ações",
        caption: "O Claude e outros apps MCP podem listar as ações da barra e executá-las. Cada app pede permissão uma vez, e tudo o que é difícil de desfazer pergunta sempre. Títulos de janelas, a área de transferência, o texto selecionado e os arquivos nunca são compartilhados.",
        setupCaption: "Para conectar um app, adicione o Vorssaint a ele como servidor MCP. O botão copia a entrada que o Claude Desktop e o Claude Code esperam.",
        copySetupButton: "Copiar configuração MCP",
        allowedAppsTitle: "Apps permitidos",
        allowedAppsEmpty: "Nenhum app pediu ainda.",
        clientPromptTitleFormat: "Permitir que “%@” use o Vorssaint?",
        clientPromptMessage: "Ele poderá listar as ações da Barra de comando e executá-las. O Vorssaint ainda pergunta antes de qualquer coisa difícil de desfazer. Você pode mudar isso em Ajustes → Barra de comando.",
        actionPromptTitleFormat: "“%1$@” quer executar “%2$@”",
        actionPromptMessage: "O Vorssaint pergunta antes porque isso é difícil de desfazer.",
        allowButton: "Permitir",
        denyButton: "Não permitir"
    )

    static let tr = AgentBridgeStrings(
        sectionTitle: "Yapay zekâ uygulamaları",
        toggle: "Yapay zekâ uygulamaları eylemleri çalıştırabilsin",
        caption: "Claude ve diğer MCP uygulamaları çubuğun eylemlerini listeleyip çalıştırabilir. Her uygulama bir kez izin ister, geri alması zor her şey ise her seferinde sorar. Pencere başlıkları, pano, seçili metin ve dosyalar asla paylaşılmaz.",
        setupCaption: "Bir uygulamayı bağlamak için Vorssaint’i ona MCP sunucusu olarak ekleyin. Düğme, Claude Desktop ve Claude Code’un beklediği girdiyi kopyalar.",
        copySetupButton: "MCP ayarını kopyala",
        allowedAppsTitle: "İzin verilen uygulamalar",
        allowedAppsEmpty: "Henüz hiçbir uygulama sormadı.",
        clientPromptTitleFormat: "“%@” Vorssaint’i kullanabilsin mi?",
        clientPromptMessage: "Komut çubuğunun eylemlerini listeleyip çalıştırabilecek. Vorssaint, geri alması zor her şeyden önce yine size sorar. Bunu Ayarlar → Komut çubuğu bölümünden değiştirebilirsiniz.",
        actionPromptTitleFormat: "“%1$@”, “%2$@” eylemini çalıştırmak istiyor",
        actionPromptMessage: "Bunun geri alınması zor olduğu için Vorssaint önce soruyor.",
        allowButton: "İzin ver",
        denyButton: "İzin verme"
    )

    static let ru = AgentBridgeStrings(
        sectionTitle: "ИИ-приложения",
        toggle: "Разрешить ИИ-приложениям запускать действия",
        caption: "Claude и другие MCP-приложения могут просматривать действия панели и запускать их. Каждое приложение спрашивает разрешение один раз, а всё, что трудно отменить, требует подтверждения каждый раз. Заголовки окон, буфер обмена, выделенный текст и файлы никогда не передаются.",
        setupCaption: "Чтобы подключить приложение, добавьте в него Vorssaint как MCP-сервер. Кнопка копирует запись, которую ожидают Claude Desktop и Claude Code.",
        copySetupButton: "Скопировать настройку MCP",
        allowedAppsTitle: "Разрешённые приложения",
        allowedAppsEmpty: "Пока ни одно приложение не спрашивало.",
        clientPromptTitleFormat: "Разрешить «%@» использовать Vorssaint?",
        clientPromptMessage: "Оно сможет просматривать действия командной панели и запускать их. Vorssaint по-прежнему спросит вас перед всем, что трудно отменить. Это можно изменить в разделе Настройки → Командная панель.",
        actionPromptTitleFormat: "«%1$@» хочет выполнить «%2$@»",
        actionPromptMessage: "Vorssaint спрашивает заранее, потому что это трудно отменить.",
        allowButton: "Разрешить",
        denyButton: "Не разрешать"
    )

    static let es = AgentBridgeStrings(
        sectionTitle: "Apps de IA",
        toggle: "Permitir que las apps de IA ejecuten acciones",
        caption: "Claude y otras apps MCP pueden ver las acciones de la barra y ejecutarlas. Cada app pide permiso una vez, y todo lo que es difícil de deshacer pregunta siempre. Los títulos de ventanas, el portapapeles, el texto seleccionado y los archivos nunca se comparten.",
        setupCaption: "Para conectar una app, añade Vorssaint como servidor MCP. El botón copia la entrada que esperan Claude Desktop y Claude Code.",
        copySetupButton: "Copiar configuración MCP",
        allowedAppsTitle: "Apps permitidas",
        allowedAppsEmpty: "Ninguna app ha preguntado todavía.",
        clientPromptTitleFormat: "¿Permitir que «%@» use Vorssaint?",
        clientPromptMessage: "Podrá ver las acciones de la Barra de comandos y ejecutarlas. Vorssaint seguirá preguntándote antes de cualquier cosa difícil de deshacer. Puedes cambiarlo en Ajustes → Barra de comandos.",
        actionPromptTitleFormat: "«%1$@» quiere ejecutar «%2$@»",
        actionPromptMessage: "Vorssaint pregunta antes porque esto es difícil de deshacer.",
        allowButton: "Permitir",
        denyButton: "No permitir"
    )

    static let sk = AgentBridgeStrings(
        sectionTitle: "Aplikácie s AI",
        toggle: "Povoliť aplikáciám s AI spúšťať akcie",
        caption: "Claude a ďalšie aplikácie MCP môžu zobraziť akcie lišty a spúšťať ich. Každá aplikácia sa spýta raz a všetko, čo sa ťažko vracia späť, sa pýta zakaždým. Názvy okien, schránka, označený text a súbory sa nikdy nezdieľajú.",
        setupCaption: "Ak chcete pripojiť aplikáciu, pridajte do nej Vorssaint ako server MCP. Tlačidlo skopíruje záznam, ktorý očakávajú Claude Desktop a Claude Code.",
        copySetupButton: "Kopírovať nastavenie MCP",
        allowedAppsTitle: "Povolené aplikácie",
        allowedAppsEmpty: "Zatiaľ sa nespýtala žiadna aplikácia.",
        clientPromptTitleFormat: "Povoliť aplikácii „%@“ používať Vorssaint?",
        clientPromptMessage: "Bude môcť zobraziť akcie Príkazovej lišty a spúšťať ich. Vorssaint sa vás aj tak spýta pred všetkým, čo sa ťažko vracia späť. Zmeniť to môžete v Nastaveniach → Príkazová lišta.",
        actionPromptTitleFormat: "„%1$@“ chce spustiť „%2$@“",
        actionPromptMessage: "Vorssaint sa pýta vopred, lebo toto sa ťažko vracia späť.",
        allowButton: "Povoliť",
        denyButton: "Nepovoliť"
    )

    static let de = AgentBridgeStrings(
        sectionTitle: "KI-Apps",
        toggle: "KI-Apps dürfen Aktionen ausführen",
        caption: "Claude und andere MCP-Apps können die Aktionen der Leiste auflisten und ausführen. Jede App fragt einmal, und alles, was sich schwer rückgängig machen lässt, fragt jedes Mal. Fenstertitel, die Zwischenablage, markierter Text und Dateien werden nie weitergegeben.",
        setupCaption: "Um eine App zu verbinden, füge Vorssaint dort als MCP-Server hinzu. Die Taste kopiert den Eintrag, den Claude Desktop und Claude Code erwarten.",
        copySetupButton: "MCP-Einrichtung kopieren",
        allowedAppsTitle: "Erlaubte Apps",
        allowedAppsEmpty: "Noch hat keine App gefragt.",
        clientPromptTitleFormat: "„%@“ erlauben, Vorssaint zu verwenden?",
        clientPromptMessage: "Die App kann dann die Aktionen der Befehlsleiste auflisten und ausführen. Vorssaint fragt trotzdem vor allem, was sich schwer rückgängig machen lässt. Du kannst das unter Einstellungen → Befehlsleiste ändern.",
        actionPromptTitleFormat: "„%1$@“ möchte „%2$@“ ausführen",
        actionPromptMessage: "Vorssaint fragt vorher, weil sich das schwer rückgängig machen lässt.",
        allowButton: "Erlauben",
        denyButton: "Nicht erlauben"
    )

    static let fr = AgentBridgeStrings(
        sectionTitle: "Apps d’IA",
        toggle: "Autoriser les apps d’IA à exécuter des actions",
        caption: "Claude et les autres apps MCP peuvent lister les actions de la barre et les exécuter. Chaque app demande une fois, et tout ce qui est difficile à annuler demande à chaque fois. Les titres de fenêtres, le presse-papiers, le texte sélectionné et les fichiers ne sont jamais partagés.",
        setupCaption: "Pour connecter une app, ajoutez-y Vorssaint comme serveur MCP. Le bouton copie l’entrée qu’attendent Claude Desktop et Claude Code.",
        copySetupButton: "Copier la configuration MCP",
        allowedAppsTitle: "Apps autorisées",
        allowedAppsEmpty: "Aucune app n’a encore demandé.",
        clientPromptTitleFormat: "Autoriser « %@ » à utiliser Vorssaint ?",
        clientPromptMessage: "Elle pourra lister les actions de la Barre de commande et les exécuter. Vorssaint vous demandera toujours avant tout ce qui est difficile à annuler. Vous pouvez changer cela dans Réglages → Barre de commande.",
        actionPromptTitleFormat: "« %1$@ » veut exécuter « %2$@ »",
        actionPromptMessage: "Vorssaint demande d’abord, car c’est difficile à annuler.",
        allowButton: "Autoriser",
        denyButton: "Ne pas autoriser"
    )

    static let it = AgentBridgeStrings(
        sectionTitle: "App di IA",
        toggle: "Consenti alle app di IA di eseguire azioni",
        caption: "Claude e le altre app MCP possono elencare le azioni della barra ed eseguirle. Ogni app chiede una volta, e tutto ciò che è difficile da annullare chiede ogni volta. Titoli delle finestre, appunti, testo selezionato e file non vengono mai condivisi.",
        setupCaption: "Per collegare un’app, aggiungi Vorssaint come server MCP. Il pulsante copia la voce che si aspettano Claude Desktop e Claude Code.",
        copySetupButton: "Copia configurazione MCP",
        allowedAppsTitle: "App consentite",
        allowedAppsEmpty: "Nessuna app ha ancora chiesto.",
        clientPromptTitleFormat: "Consentire a “%@” di usare Vorssaint?",
        clientPromptMessage: "Potrà elencare le azioni della Barra dei comandi ed eseguirle. Vorssaint ti chiederà comunque prima di qualsiasi cosa difficile da annullare. Puoi cambiarlo in Impostazioni → Barra dei comandi.",
        actionPromptTitleFormat: "“%1$@” vuole eseguire “%2$@”",
        actionPromptMessage: "Vorssaint chiede prima perché è difficile da annullare.",
        allowButton: "Consenti",
        denyButton: "Non consentire"
    )

    static let ja = AgentBridgeStrings(
        sectionTitle: "AI アプリ",
        toggle: "AI アプリにアクションの実行を許可",
        caption: "Claude などの MCP アプリが、バーのアクションを一覧表示して実行できます。アプリごとに一度だけ確認し、元に戻しにくい操作は毎回確認します。ウインドウのタイトル、クリップボード、選択したテキスト、ファイルは共有されません。",
        setupCaption: "アプリを接続するには、Vorssaint を MCP サーバとして追加します。ボタンで Claude Desktop と Claude Code 用の設定をコピーできます。",
        copySetupButton: "MCP 設定をコピー",
        allowedAppsTitle: "許可したアプリ",
        allowedAppsEmpty: "まだ確認を求めたアプリはありません。",
        clientPromptTitleFormat: "“%@”に Vorssaint の使用を許可しますか？",
        clientPromptMessage: "コマンドバーのアクションを一覧表示して実行できるようになります。元に戻しにくい操作の前には Vorssaint が引き続き確認します。この設定は 設定 → コマンドバー で変更できます。",
        actionPromptTitleFormat: "“%1$@”が“%2$@”を実行しようとしています",
        actionPromptMessage: "元に戻しにくい操作のため、Vorssaint が先に確認しています。",
        allowButton: "許可",
        denyButton: "許可しない"
    )

    static let ko = AgentBridgeStrings(
        sectionTitle: "AI 앱",
        toggle: "AI 앱이 동작을 실행하도록 허용",
        caption: "Claude 및 기타 MCP 앱이 막대의 동작을 나열하고 실행할 수 있습니다. 앱마다 한 번 묻고, 되돌리기 어려운 동작은 매번 묻습니다. 윈도우 제목, 클립보드, 선택한 텍스트와 파일은 절대 공유되지 않습니다.",
        setupCaption: "앱을 연결하려면 Vorssaint를 MCP 서버로 추가하세요. 버튼을 누르면 Claude Desktop과 Claude Code에 필요한 항목이 복사됩니다.",
        copySetupButton: "MCP 설정 복사",
        allowedAppsTitle: "허용된 앱",
        allowedAppsEmpty: "아직 요청한 앱이 없습니다.",
        clientPromptTitleFormat: "‘%@’에서 Vorssaint를 사용하도록 허용하겠습니까?",
        clientPromptMessage: "명령 막대의 동작을 나열하고 실행할 수 있게 됩니다. 되돌리기 어려운 동작 전에는 Vorssaint가 계속 묻습니다. 설정 → 명령 막대에서 변경할 수 있습니다.",
        actionPromptTitleFormat: "‘%1$@’에서 ‘%2$@’을(를) 실행하려고 합니다",
        actionPromptMessage: "되돌리기 어려운 동작이므로 Vorssaint가 먼저 묻습니다.",
        allowButton: "허용",
        denyButton: "허용 안 함"
    )

    static let zhHans = AgentBridgeStrings(
        sectionTitle: "AI 应用",
        toggle: "允许 AI 应用运行操作",
        caption: "Claude 和其他 MCP 应用可以列出命令栏中的操作并运行它们。每个应用只询问一次，难以撤销的操作每次都会询问。窗口标题、剪贴板、所选文本和文件永远不会被共享。",
        setupCaption: "要连接应用，请将 Vorssaint 添加为它的 MCP 服务器。此按钮会拷贝 Claude Desktop 和 Claude Code 所需的条目。",
        copySetupButton: "拷贝 MCP 设置",
        allowedAppsTitle: "已允许的应用",
        allowedAppsEmpty: "还没有应用请求过。",
        clientPromptTitleFormat: "允许“%@”使用 Vorssaint 吗？",
        clientPromptMessage: "它将能够列出命令栏中的操作并运行它们。在执行任何难以撤销的操作前，Vorssaint 仍会先询问你。你可以在 设置 → 命令栏 中更改。",
        actionPromptTitleFormat: "“%1$@”想要运行“%2$@”",
        actionPromptMessage: "此操作难以撤销，因此 Vorssaint 会先询问。",
        allowButton: "允许",
        denyButton: "不允许"
    )

    static let zhTW = AgentBridgeStrings(
        sectionTitle: "AI 應用程式",
        toggle: "允許 AI 應用程式執行動作",
        caption: "Claude 和其他 MCP 應用程式可以列出指令列中的動作並執行。每個應用程式只會詢問一次，難以復原的動作則每次都會詢問。視窗標題、剪貼簿、所選文字和檔案永遠不會被分享。",
        setupCaption: "若要連接應用程式，請將 Vorssaint 加入為它的 MCP 伺服器。此按鈕會拷貝 Claude Desktop 和 Claude Code 所需的項目。",
        copySetupButton: "拷貝 MCP 設定",
        allowedAppsTitle: "已允許的應用程式",
        allowedAppsEmpty: "還沒有應用程式提出要求。",
        clientPromptTitleFormat: "允許「%@」使用 Vorssaint 嗎？",
        clientPromptMessage: "它將能列出指令列中的動作並執行。在任何難以復原的動作前，Vorssaint 仍會先詢問你。你可以在 設定 → 指令列 中更改。",
        actionPromptTitleFormat: "「%1$@」想要執行「%2$@」",
        actionPromptMessage: "此動作難以復原，因此 Vorssaint 會先詢問。",
        allowButton: "允許",
        denyButton: "不允許"
    )

    static let zhHK = AgentBridgeStrings(
        sectionTitle: "AI 應用程式",
        toggle: "允許 AI 應用程式執行動作",
        caption: "Claude 和其他 MCP 應用程式可以列出指令列中的動作並執行。每個應用程式只會詢問一次，難以還原的動作則每次都會詢問。視窗標題、剪貼簿、所選文字和檔案永遠不會被分享。",
        setupCaption: "如要連接應用程式，請將 Vorssaint 加入為它的 MCP 伺服器。此按鈕會拷貝 Claude Desktop 和 Claude Code 所需的項目。",
        copySetupButton: "拷貝 MCP 設定",
        allowedAppsTitle: "已允許的應用程式",
        allowedAppsEmpty: "仍未有應用程式提出要求。",
        clientPromptTitleFormat: "允許「%@」使用 Vorssaint 嗎？",
        clientPromptMessage: "它將可以列出指令列中的動作並執行。在任何難以還原的動作前，Vorssaint 仍會先詢問你。你可以在 設定 → 指令列 中更改。",
        actionPromptTitleFormat: "「%1$@」想執行「%2$@」",
        actionPromptMessage: "此動作難以還原，因此 Vorssaint 會先詢問。",
        allowButton: "允許",
        denyButton: "不允許"
    )

    static let uk = AgentBridgeStrings(
        sectionTitle: "ШІ-застосунки",
        toggle: "Дозволити ШІ-застосункам запускати дії",
        caption: "Claude та інші MCP-застосунки можуть переглядати дії панелі й запускати їх. Кожен застосунок питає дозволу один раз, а все, що важко скасувати, потребує підтвердження щоразу. Заголовки вікон, буфер обміну, виділений текст і файли ніколи не передаються.",
        setupCaption: "Щоб під’єднати застосунок, додайте до нього Vorssaint як MCP-сервер. Кнопка копіює запис, який очікують Claude Desktop і Claude Code.",
        copySetupButton: "Скопіювати налаштування MCP",
        allowedAppsTitle: "Дозволені застосунки",
        allowedAppsEmpty: "Поки що жоден застосунок не питав.",
        clientPromptTitleFormat: "Дозволити «%@» використовувати Vorssaint?",
        clientPromptMessage: "Він зможе переглядати дії панелі команд і запускати їх. Vorssaint і далі питатиме вас перед усім, що важко скасувати. Це можна змінити в Налаштуваннях → Панель команд.",
        actionPromptTitleFormat: "«%1$@» хоче виконати «%2$@»",
        actionPromptMessage: "Vorssaint питає заздалегідь, бо це важко скасувати.",
        allowButton: "Дозволити",
        denyButton: "Не дозволяти"
    )
}
