// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

import Foundation

/// The AI page's status list, its alerts and their options.
struct NotchAgentStatusStrings {
    let waitingFormat: String
    let moreFormat: String
    let appOpen: String
    let lastRunFormat: String
    let noSessions: String
    let installed: String
    let notInstalled: String
    let notRunning: String
    let untitled: String
    let permissionToolFormat: String
    let permission: String
    let question: String
    let input: String
    let needsYouChip: String
    let doneFormat: String
    let stoppedChip: String
    let working: String
    let open: String
    let dismiss: String
    let needsYouFormat: String
    let stoppedFormat: String
    let layoutTitle: String
    let layoutStatus: String
    let layoutCards: String
    let layoutHint: String
    let needsYouAlert: String
    let alertSound: String
    let skipFrontmost: String
    let hooksTitle: String
    let hooksReady: String
    let hooksPartial: String
    let hooksMissing: String
    let hooksHelp: String
    let copyHooks: String
    let copied: String
    let antigravityNote: String

    func waiting(_ count: String) -> String { String(format: waitingFormat, count) }
    func more(_ count: String) -> String { String(format: moreFormat, count) }
    func lastRun(_ when: String) -> String { String(format: lastRunFormat, when) }
    func done(_ ago: String) -> String { String(format: doneFormat, ago) }
    func needsYou(_ agent: String) -> String { String(format: needsYouFormat, agent) }
    func stopped(_ agent: String) -> String { String(format: stoppedFormat, agent) }

    /// Why a session waits, naming the tool a permission is for when known.
    func attention(_ attention: AgentAttention, tool: String) -> String {
        switch attention {
        case .permission: return tool.isEmpty ? permission : String(format: permissionToolFormat, tool)
        case .question: return question
        case .input: return input
        }
    }

    func layout(_ layout: NotchAgentLayout) -> String {
        switch layout {
        case .status: return layoutStatus
        case .cards: return layoutCards
        }
    }
}

extension FeatureStrings {
    static func notchAgentStatus(_ language: AppLanguage) -> NotchAgentStatusStrings {
        switch language {
        case .enUS: return .enUS
        case .ptBR: return .ptBR
        case .es: return .es
        case .sk: return .sk
        case .de: return .de
        case .fr: return .fr
        case .it: return .it
        case .ru: return .ru
        case .tr: return .tr
        case .ja: return .ja
        case .ko: return .ko
        case .uk: return .uk
        case .zhHans: return .zhHans
        case .zhTW: return .zhTW
        case .zhHK: return .zhHK
        }
    }
}

extension NotchAgentStatusStrings {
    static let enUS = NotchAgentStatusStrings(
        waitingFormat: "%@ waiting",
        moreFormat: "%@ more",
        appOpen: "App open",
        lastRunFormat: "Last run %@",
        noSessions: "No sessions yet",
        installed: "Installed",
        notInstalled: "Not installed",
        notRunning: "Not running",
        untitled: "Untitled session",
        permissionToolFormat: "Asks permission to run %@",
        permission: "Asks for permission",
        question: "Has a question for you",
        input: "Waiting for your input",
        needsYouChip: "Needs you",
        doneFormat: "Done %@",
        stoppedChip: "Stopped",
        working: "Working",
        open: "Open",
        dismiss: "Dismiss",
        needsYouFormat: "%@ needs you",
        stoppedFormat: "%@ stopped on an error",
        layoutTitle: "Page shows",
        layoutStatus: "Agent status",
        layoutCards: "Usage cards",
        layoutHint: "Agent status lists Claude, ChatGPT, OpenCode and Antigravity with what each one is doing now. Usage cards show spending, models and history.",
        needsYouAlert: "When Claude Code needs you",
        alertSound: "Play a chime",
        skipFrontmost: "Not while its app is in front",
        hooksTitle: "Claude Code hooks",
        hooksReady: "Set up. Claude Code tells the Dynamic Island when a session finishes or needs you.",
        hooksPartial: "Partly set up. Copy the hooks again and put them in place of the old ones.",
        hooksMissing: "Not set up. The page still shows sessions at work, but not when one finishes or needs you.",
        hooksHelp: "Add these to the hooks in ~/.claude/settings.json. They pass this app only the id, folder, title and state of each session.",
        copyHooks: "Copy hooks",
        copied: "Copied",
        antigravityNote: "Antigravity keeps no log this app can read, so its row says only whether it is open.")

    static let ptBR = NotchAgentStatusStrings(
        waitingFormat: "%@ aguardando",
        moreFormat: "Mais %@",
        appOpen: "App aberto",
        lastRunFormat: "Último uso: %@",
        noSessions: "Nenhuma sessão ainda",
        installed: "Instalado",
        notInstalled: "Não instalado",
        notRunning: "Fechado",
        untitled: "Sessão sem título",
        permissionToolFormat: "Pede permissão para usar %@",
        permission: "Pede permissão",
        question: "Tem uma pergunta para você",
        input: "Aguardando sua resposta",
        needsYouChip: "Precisa de você",
        doneFormat: "Concluído %@",
        stoppedChip: "Parado",
        working: "Trabalhando",
        open: "Abrir",
        dismiss: "Dispensar",
        needsYouFormat: "%@ precisa de você",
        stoppedFormat: "%@ parou por um erro",
        layoutTitle: "A página mostra",
        layoutStatus: "Status dos agentes",
        layoutCards: "Cartões de uso",
        layoutHint: "Status dos agentes lista Claude, ChatGPT, OpenCode e Antigravity com o que cada um está fazendo agora. Cartões de uso mostram gastos, modelos e histórico.",
        needsYouAlert: "Quando o Claude Code precisar de você",
        alertSound: "Tocar um som",
        skipFrontmost: "Não com o app dele em primeiro plano",
        hooksTitle: "Hooks do Claude Code",
        hooksReady: "Configurados. O Claude Code avisa o Dynamic Island quando uma sessão termina ou precisa de você.",
        hooksPartial: "Configurados em parte. Copie os hooks de novo e troque os antigos por eles.",
        hooksMissing: "Não configurados. A página ainda mostra as sessões em andamento, mas não quando uma termina ou precisa de você.",
        hooksHelp: "Adicione estes aos hooks em ~/.claude/settings.json. Eles passam a este app só o id, a pasta, o título e o estado de cada sessão.",
        copyHooks: "Copiar hooks",
        copied: "Copiado",
        antigravityNote: "O Antigravity não guarda um registro que este app possa ler, então a linha dele só diz se está aberto.")

    static let es = NotchAgentStatusStrings(
        waitingFormat: "%@ en espera",
        moreFormat: "%@ más",
        appOpen: "App abierta",
        lastRunFormat: "Último uso: %@",
        noSessions: "Aún no hay sesiones",
        installed: "Instalada",
        notInstalled: "No instalada",
        notRunning: "Cerrada",
        untitled: "Sesión sin título",
        permissionToolFormat: "Pide permiso para usar %@",
        permission: "Pide permiso",
        question: "Tiene una pregunta para ti",
        input: "Espera tu respuesta",
        needsYouChip: "Te necesita",
        doneFormat: "Terminó %@",
        stoppedChip: "Detenida",
        working: "Trabajando",
        open: "Abrir",
        dismiss: "Descartar",
        needsYouFormat: "%@ te necesita",
        stoppedFormat: "%@ se detuvo por un error",
        layoutTitle: "La página muestra",
        layoutStatus: "Estado de los agentes",
        layoutCards: "Tarjetas de uso",
        layoutHint: "Estado de los agentes muestra Claude, ChatGPT, OpenCode y Antigravity con lo que hace cada uno ahora. Las tarjetas de uso muestran gasto, modelos e historial.",
        needsYouAlert: "Cuando Claude Code te necesite",
        alertSound: "Reproducir un sonido",
        skipFrontmost: "No con su app en primer plano",
        hooksTitle: "Hooks de Claude Code",
        hooksReady: "Configurados. Claude Code avisa al Dynamic Island cuando una sesión termina o te necesita.",
        hooksPartial: "Configurados en parte. Copia los hooks otra vez y pon los nuevos en lugar de los anteriores.",
        hooksMissing: "Sin configurar. La página sigue mostrando las sesiones en curso, pero no cuándo una termina o te necesita.",
        hooksHelp: "Añádelos a los hooks de ~/.claude/settings.json. Solo pasan a esta app el id, la carpeta, el título y el estado de cada sesión.",
        copyHooks: "Copiar hooks",
        copied: "Copiado",
        antigravityNote: "Antigravity no guarda un registro que esta app pueda leer, así que su fila solo dice si está abierta.")

    static let sk = NotchAgentStatusStrings(
        waitingFormat: "Čaká: %@",
        moreFormat: "Ďalšie: %@",
        appOpen: "Aplikácia je otvorená",
        lastRunFormat: "Naposledy: %@",
        noSessions: "Zatiaľ žiadne relácie",
        installed: "Nainštalované",
        notInstalled: "Nenainštalované",
        notRunning: "Nie je spustené",
        untitled: "Relácia bez názvu",
        permissionToolFormat: "Žiada o povolenie spustiť %@",
        permission: "Žiada o povolenie",
        question: "Má pre vás otázku",
        input: "Čaká na vašu odpoveď",
        needsYouChip: "Potrebuje vás",
        doneFormat: "Hotovo %@",
        stoppedChip: "Zastavené",
        working: "Pracuje",
        open: "Otvoriť",
        dismiss: "Zavrieť",
        needsYouFormat: "%@ vás potrebuje",
        stoppedFormat: "%@ sa zastavil pre chybu",
        layoutTitle: "Stránka zobrazuje",
        layoutStatus: "Stav agentov",
        layoutCards: "Karty využitia",
        layoutHint: "Stav agentov ukazuje Claude, ChatGPT, OpenCode a Antigravity a čo práve robia. Karty využitia ukazujú výdavky, modely a históriu.",
        needsYouAlert: "Keď vás Claude Code potrebuje",
        alertSound: "Prehrať zvuk",
        skipFrontmost: "Nie, keď je jeho aplikácia vpredu",
        hooksTitle: "Hooky Claude Code",
        hooksReady: "Nastavené. Claude Code dá Dynamic Island vedieť, keď relácia skončí alebo vás potrebuje.",
        hooksPartial: "Nastavené čiastočne. Skopírujte hooky znova a nahraďte nimi staré.",
        hooksMissing: "Nenastavené. Stránka stále ukazuje bežiace relácie, ale nie, keď niektorá skončí alebo vás potrebuje.",
        hooksHelp: "Pridajte ich do časti hooks v ~/.claude/settings.json. Tejto aplikácii odovzdajú len id, priečinok, názov a stav každej relácie.",
        copyHooks: "Kopírovať hooky",
        copied: "Skopírované",
        antigravityNote: "Antigravity nevedie záznam, ktorý by táto aplikácia vedela čítať, preto jeho riadok ukazuje len to, či je otvorený.")

    static let de = NotchAgentStatusStrings(
        waitingFormat: "Wartet: %@",
        moreFormat: "%@ weitere",
        appOpen: "App geöffnet",
        lastRunFormat: "Zuletzt %@",
        noSessions: "Noch keine Sitzungen",
        installed: "Installiert",
        notInstalled: "Nicht installiert",
        notRunning: "Nicht geöffnet",
        untitled: "Sitzung ohne Titel",
        permissionToolFormat: "Bittet um Erlaubnis für %@",
        permission: "Bittet um Erlaubnis",
        question: "Hat eine Frage an dich",
        input: "Wartet auf deine Eingabe",
        needsYouChip: "Braucht dich",
        doneFormat: "Fertig %@",
        stoppedChip: "Angehalten",
        working: "Arbeitet",
        open: "Öffnen",
        dismiss: "Schließen",
        needsYouFormat: "%@ braucht dich",
        stoppedFormat: "%@ wegen eines Fehlers angehalten",
        layoutTitle: "Seite zeigt",
        layoutStatus: "Agentenstatus",
        layoutCards: "Nutzungskarten",
        layoutHint: "Der Agentenstatus zeigt Claude, ChatGPT, OpenCode und Antigravity und was jeder gerade tut. Nutzungskarten zeigen Ausgaben, Modelle und Verlauf.",
        needsYouAlert: "Wenn Claude Code dich braucht",
        alertSound: "Ton abspielen",
        skipFrontmost: "Nicht, wenn seine App vorne ist",
        hooksTitle: "Claude Code Hooks",
        hooksReady: "Eingerichtet. Claude Code meldet dem Dynamic Island, wenn eine Sitzung fertig ist oder dich braucht.",
        hooksPartial: "Teilweise eingerichtet. Kopiere die Hooks erneut und ersetze damit die alten.",
        hooksMissing: "Nicht eingerichtet. Die Seite zeigt laufende Sitzungen, aber nicht, wenn eine fertig ist oder dich braucht.",
        hooksHelp: "Füge sie bei den Hooks in ~/.claude/settings.json hinzu. Sie geben dieser App nur ID, Ordner, Titel und Status jeder Sitzung weiter.",
        copyHooks: "Hooks kopieren",
        copied: "Kopiert",
        antigravityNote: "Antigravity führt kein Protokoll, das diese App lesen kann, daher zeigt seine Zeile nur, ob es geöffnet ist.")

    static let fr = NotchAgentStatusStrings(
        waitingFormat: "%@ en attente",
        moreFormat: "%@ de plus",
        appOpen: "App ouverte",
        lastRunFormat: "Dernière session · %@",
        noSessions: "Aucune session pour l’instant",
        installed: "Installée",
        notInstalled: "Non installée",
        notRunning: "Fermée",
        untitled: "Session sans titre",
        permissionToolFormat: "Demande l’autorisation d’utiliser %@",
        permission: "Demande une autorisation",
        question: "A une question pour vous",
        input: "Attend votre réponse",
        needsYouChip: "Vous attend",
        doneFormat: "Terminé %@",
        stoppedChip: "Arrêtée",
        working: "En cours",
        open: "Ouvrir",
        dismiss: "Ignorer",
        needsYouFormat: "%@ a besoin de vous",
        stoppedFormat: "%@ s’est arrêté sur une erreur",
        layoutTitle: "La page affiche",
        layoutStatus: "État des agents",
        layoutCards: "Cartes d’utilisation",
        layoutHint: "L’état des agents liste Claude, ChatGPT, OpenCode et Antigravity avec ce que fait chacun en ce moment. Les cartes d’utilisation montrent les dépenses, les modèles et l’historique.",
        needsYouAlert: "Quand Claude Code a besoin de vous",
        alertSound: "Jouer un son",
        skipFrontmost: "Pas quand son app est au premier plan",
        hooksTitle: "Hooks de Claude Code",
        hooksReady: "Configurés. Claude Code prévient le Dynamic Island quand une session se termine ou a besoin de vous.",
        hooksPartial: "Configurés en partie. Copiez à nouveau les hooks et remplacez les anciens.",
        hooksMissing: "Non configurés. La page montre toujours les sessions en cours, mais pas quand l’une se termine ou a besoin de vous.",
        hooksHelp: "Ajoutez-les aux hooks de ~/.claude/settings.json. Ils ne transmettent à cette app que l’identifiant, le dossier, le titre et l’état de chaque session.",
        copyHooks: "Copier les hooks",
        copied: "Copié",
        antigravityNote: "Antigravity ne tient aucun journal que cette app peut lire, sa ligne indique donc seulement s’il est ouvert.")

    static let it = NotchAgentStatusStrings(
        waitingFormat: "%@ in attesa",
        moreFormat: "Altre %@",
        appOpen: "App aperta",
        lastRunFormat: "Ultimo uso · %@",
        noSessions: "Ancora nessuna sessione",
        installed: "Installata",
        notInstalled: "Non installata",
        notRunning: "Chiusa",
        untitled: "Sessione senza titolo",
        permissionToolFormat: "Chiede il permesso di usare %@",
        permission: "Chiede un permesso",
        question: "Ha una domanda per te",
        input: "Attende una tua risposta",
        needsYouChip: "Ti aspetta",
        doneFormat: "Finito %@",
        stoppedChip: "Interrotta",
        working: "Al lavoro",
        open: "Apri",
        dismiss: "Ignora",
        needsYouFormat: "%@ ha bisogno di te",
        stoppedFormat: "%@ si è fermato per un errore",
        layoutTitle: "La pagina mostra",
        layoutStatus: "Stato degli agenti",
        layoutCards: "Schede di utilizzo",
        layoutHint: "Stato degli agenti elenca Claude, ChatGPT, OpenCode e Antigravity con quello che ognuno sta facendo. Le schede di utilizzo mostrano spesa, modelli e cronologia.",
        needsYouAlert: "Quando Claude Code ha bisogno di te",
        alertSound: "Riproduci un suono",
        skipFrontmost: "Non quando la sua app è in primo piano",
        hooksTitle: "Hook di Claude Code",
        hooksReady: "Configurati. Claude Code avvisa il Dynamic Island quando una sessione finisce o ha bisogno di te.",
        hooksPartial: "Configurati in parte. Copia di nuovo gli hook e sostituisci quelli vecchi.",
        hooksMissing: "Non configurati. La pagina mostra ancora le sessioni in corso, ma non quando una finisce o ha bisogno di te.",
        hooksHelp: "Aggiungili agli hook in ~/.claude/settings.json. Passano a questa app solo id, cartella, titolo e stato di ogni sessione.",
        copyHooks: "Copia hook",
        copied: "Copiato",
        antigravityNote: "Antigravity non tiene un registro che questa app possa leggere, quindi la sua riga dice solo se è aperta.")

    static let ru = NotchAgentStatusStrings(
        waitingFormat: "Ждут: %@",
        moreFormat: "Ещё %@",
        appOpen: "Приложение открыто",
        lastRunFormat: "Последний запуск: %@",
        noSessions: "Сессий пока нет",
        installed: "Установлено",
        notInstalled: "Не установлено",
        notRunning: "Не запущено",
        untitled: "Сессия без названия",
        permissionToolFormat: "Просит разрешения на %@",
        permission: "Просит разрешения",
        question: "Задаёт вам вопрос",
        input: "Ждёт вашего ответа",
        needsYouChip: "Ждёт вас",
        doneFormat: "Готово %@",
        stoppedChip: "Остановлено",
        working: "Работает",
        open: "Открыть",
        dismiss: "Закрыть",
        needsYouFormat: "%@ ждёт вас",
        stoppedFormat: "%@ остановился из-за ошибки",
        layoutTitle: "На странице",
        layoutStatus: "Состояние агентов",
        layoutCards: "Карточки использования",
        layoutHint: "Состояние агентов показывает Claude, ChatGPT, OpenCode и Antigravity и то, чем каждый занят сейчас. Карточки использования показывают расходы, модели и историю.",
        needsYouAlert: "Когда Claude Code ждёт вас",
        alertSound: "Воспроизводить звук",
        skipFrontmost: "Не когда его приложение на переднем плане",
        hooksTitle: "Хуки Claude Code",
        hooksReady: "Настроены. Claude Code сообщает Dynamic Island, когда сессия завершена или ждёт вас.",
        hooksPartial: "Настроены частично. Скопируйте хуки снова и замените ими старые.",
        hooksMissing: "Не настроены. Страница по-прежнему показывает идущие сессии, но не то, когда сессия завершена или ждёт вас.",
        hooksHelp: "Добавьте их в раздел hooks файла ~/.claude/settings.json. Они передают этому приложению только идентификатор, папку, название и состояние каждой сессии.",
        copyHooks: "Скопировать хуки",
        copied: "Скопировано",
        antigravityNote: "Antigravity не ведёт журнал, который может прочитать это приложение, поэтому его строка показывает только, открыто ли оно.")

    static let tr = NotchAgentStatusStrings(
        waitingFormat: "%@ bekliyor",
        moreFormat: "%@ tane daha",
        appOpen: "Uygulama açık",
        lastRunFormat: "Son çalışma: %@",
        noSessions: "Henüz oturum yok",
        installed: "Yüklü",
        notInstalled: "Yüklü değil",
        notRunning: "Çalışmıyor",
        untitled: "Adsız oturum",
        permissionToolFormat: "%@ çalıştırmak için izin istiyor",
        permission: "İzin istiyor",
        question: "Sana bir sorusu var",
        input: "Yanıtını bekliyor",
        needsYouChip: "Seni bekliyor",
        doneFormat: "Bitti %@",
        stoppedChip: "Durdu",
        working: "Çalışıyor",
        open: "Aç",
        dismiss: "Kapat",
        needsYouFormat: "%@ seni bekliyor",
        stoppedFormat: "%@ bir hata nedeniyle durdu",
        layoutTitle: "Sayfada gösterilen",
        layoutStatus: "Ajan durumu",
        layoutCards: "Kullanım kartları",
        layoutHint: "Ajan durumu Claude, ChatGPT, OpenCode ve Antigravity’yi her birinin şu an ne yaptığıyla listeler. Kullanım kartları harcamayı, modelleri ve geçmişi gösterir.",
        needsYouAlert: "Claude Code seni beklediğinde",
        alertSound: "Ses çal",
        skipFrontmost: "Uygulaması öndeyken değil",
        hooksTitle: "Claude Code kancaları",
        hooksReady: "Kuruldu. Claude Code bir oturum bittiğinde ya da seni beklediğinde Dynamic Island’a haber verir.",
        hooksPartial: "Kısmen kuruldu. Kancaları yeniden kopyala ve eskilerinin yerine koy.",
        hooksMissing: "Kurulmadı. Sayfa çalışan oturumları yine gösterir, ama birinin bittiğini ya da seni beklediğini göstermez.",
        hooksHelp: "Bunları ~/.claude/settings.json içindeki hooks bölümüne ekle. Bu uygulamaya her oturumun yalnızca kimliğini, klasörünü, başlığını ve durumunu iletirler.",
        copyHooks: "Kancaları kopyala",
        copied: "Kopyalandı",
        antigravityNote: "Antigravity bu uygulamanın okuyabileceği bir kayıt tutmaz, bu yüzden satırı yalnızca açık olup olmadığını gösterir.")

    static let ja = NotchAgentStatusStrings(
        waitingFormat: "%@件が対応待ち",
        moreFormat: "ほか%@件",
        appOpen: "アプリ起動中",
        lastRunFormat: "最終実行 %@",
        noSessions: "セッションはまだありません",
        installed: "インストール済み",
        notInstalled: "未インストール",
        notRunning: "起動していません",
        untitled: "無題のセッション",
        permissionToolFormat: "%@の実行許可を求めています",
        permission: "許可を求めています",
        question: "質問があります",
        input: "入力を待っています",
        needsYouChip: "対応が必要",
        doneFormat: "完了 %@",
        stoppedChip: "停止",
        working: "作業中",
        open: "開く",
        dismiss: "閉じる",
        needsYouFormat: "%@が対応を待っています",
        stoppedFormat: "%@がエラーで停止しました",
        layoutTitle: "ページの表示内容",
        layoutStatus: "エージェントの状態",
        layoutCards: "使用状況カード",
        layoutHint: "エージェントの状態では、Claude、ChatGPT、OpenCode、Antigravityがそれぞれ今何をしているかを一覧にします。使用状況カードでは、費用、モデル、履歴を表示します。",
        needsYouAlert: "Claude Codeが対応を待っているとき",
        alertSound: "サウンドを鳴らす",
        skipFrontmost: "そのアプリが前面にあるときは除く",
        hooksTitle: "Claude Codeのフック",
        hooksReady: "設定済み。セッションが完了したときや対応を待っているときに、Claude CodeがDynamic Islandに知らせます。",
        hooksPartial: "一部のみ設定済み。フックをもう一度コピーして、古いものと置き換えてください。",
        hooksMissing: "未設定。実行中のセッションは表示されますが、完了や対応待ちは表示されません。",
        hooksHelp: "~/.claude/settings.jsonのhooksに追加してください。このアプリに渡すのは、各セッションのID、フォルダ、タイトル、状態だけです。",
        copyHooks: "フックをコピー",
        copied: "コピーしました",
        antigravityNote: "Antigravityにはこのアプリが読める記録がないため、行には起動しているかどうかだけが表示されます。")

    static let ko = NotchAgentStatusStrings(
        waitingFormat: "%@개 대기 중",
        moreFormat: "%@개 더",
        appOpen: "앱 열림",
        lastRunFormat: "마지막 실행 %@",
        noSessions: "아직 세션 없음",
        installed: "설치됨",
        notInstalled: "설치되지 않음",
        notRunning: "실행 중 아님",
        untitled: "제목 없는 세션",
        permissionToolFormat: "%@ 실행 권한 요청",
        permission: "권한 요청",
        question: "질문이 있음",
        input: "입력 대기 중",
        needsYouChip: "확인 필요",
        doneFormat: "완료 %@",
        stoppedChip: "중지됨",
        working: "작업 중",
        open: "열기",
        dismiss: "닫기",
        needsYouFormat: "%@에서 확인이 필요합니다",
        stoppedFormat: "%@ 오류로 중지됨",
        layoutTitle: "페이지 표시",
        layoutStatus: "에이전트 상태",
        layoutCards: "사용량 카드",
        layoutHint: "에이전트 상태는 Claude, ChatGPT, OpenCode, Antigravity가 지금 각각 무엇을 하는지 보여 줍니다. 사용량 카드는 비용, 모델, 기록을 보여 줍니다.",
        needsYouAlert: "Claude Code에서 확인이 필요할 때",
        alertSound: "소리 재생",
        skipFrontmost: "해당 앱이 앞에 있을 때는 제외",
        hooksTitle: "Claude Code 훅",
        hooksReady: "설정됨. 세션이 끝나거나 확인이 필요하면 Claude Code가 Dynamic Island에 알립니다.",
        hooksPartial: "일부만 설정됨. 훅을 다시 복사해 기존 훅을 바꾸세요.",
        hooksMissing: "설정되지 않음. 작업 중인 세션은 계속 보이지만, 세션이 끝나거나 확인이 필요한 때는 보이지 않습니다.",
        hooksHelp: "~/.claude/settings.json의 hooks에 추가하세요. 이 앱에는 각 세션의 ID, 폴더, 제목, 상태만 전달됩니다.",
        copyHooks: "훅 복사",
        copied: "복사됨",
        antigravityNote: "Antigravity는 이 앱이 읽을 수 있는 기록을 남기지 않으므로, 행에는 열려 있는지만 표시됩니다.")

    static let uk = NotchAgentStatusStrings(
        waitingFormat: "Чекають: %@",
        moreFormat: "Ще %@",
        appOpen: "Програму відкрито",
        lastRunFormat: "Останній запуск: %@",
        noSessions: "Сеансів ще немає",
        installed: "Встановлено",
        notInstalled: "Не встановлено",
        notRunning: "Не запущено",
        untitled: "Сеанс без назви",
        permissionToolFormat: "Просить дозволу на %@",
        permission: "Просить дозволу",
        question: "Має до вас запитання",
        input: "Чекає на вашу відповідь",
        needsYouChip: "Чекає на вас",
        doneFormat: "Готово %@",
        stoppedChip: "Зупинено",
        working: "Працює",
        open: "Відкрити",
        dismiss: "Закрити",
        needsYouFormat: "%@ чекає на вас",
        stoppedFormat: "%@ зупинився через помилку",
        layoutTitle: "На сторінці",
        layoutStatus: "Стан агентів",
        layoutCards: "Картки використання",
        layoutHint: "Стан агентів показує Claude, ChatGPT, OpenCode і Antigravity та те, чим кожен зайнятий зараз. Картки використання показують витрати, моделі та історію.",
        needsYouAlert: "Коли Claude Code чекає на вас",
        alertSound: "Відтворювати звук",
        skipFrontmost: "Не коли його програма на передньому плані",
        hooksTitle: "Хуки Claude Code",
        hooksReady: "Налаштовано. Claude Code повідомляє Dynamic Island, коли сеанс завершено або він чекає на вас.",
        hooksPartial: "Налаштовано частково. Скопіюйте хуки знову й замініть ними старі.",
        hooksMissing: "Не налаштовано. Сторінка й далі показує активні сеанси, але не те, коли сеанс завершено чи він чекає на вас.",
        hooksHelp: "Додайте їх до розділу hooks у ~/.claude/settings.json. Вони передають цій програмі лише ідентифікатор, теку, назву та стан кожного сеансу.",
        copyHooks: "Скопіювати хуки",
        copied: "Скопійовано",
        antigravityNote: "Antigravity не веде журналу, який може прочитати ця програма, тому його рядок показує лише, чи вона відкрита.")

    static let zhHans = NotchAgentStatusStrings(
        waitingFormat: "%@ 个待处理",
        moreFormat: "另外 %@ 个",
        appOpen: "App 已打开",
        lastRunFormat: "上次运行 %@",
        noSessions: "暂无会话",
        installed: "已安装",
        notInstalled: "未安装",
        notRunning: "未运行",
        untitled: "无标题会话",
        permissionToolFormat: "请求运行 %@ 的权限",
        permission: "请求权限",
        question: "有问题要问你",
        input: "等待你的输入",
        needsYouChip: "需要你",
        doneFormat: "%@完成",
        stoppedChip: "已停止",
        working: "工作中",
        open: "打开",
        dismiss: "关闭",
        needsYouFormat: "%@ 需要你",
        stoppedFormat: "%@ 因错误停止",
        layoutTitle: "页面显示",
        layoutStatus: "智能体状态",
        layoutCards: "用量卡片",
        layoutHint: "智能体状态列出 Claude、ChatGPT、OpenCode 和 Antigravity 当前各自在做什么。用量卡片显示花费、模型和历史。",
        needsYouAlert: "Claude Code 需要你时",
        alertSound: "播放提示音",
        skipFrontmost: "其 App 在前台时除外",
        hooksTitle: "Claude Code 钩子",
        hooksReady: "已设置。会话完成或需要你时，Claude Code 会通知 Dynamic Island。",
        hooksPartial: "部分已设置。请再次拷贝钩子并替换旧的。",
        hooksMissing: "未设置。页面仍会显示正在进行的会话，但不会显示会话何时完成或需要你。",
        hooksHelp: "将它们添加到 ~/.claude/settings.json 的 hooks 中。它们只向此 App 传递每个会话的 ID、文件夹、标题和状态。",
        copyHooks: "拷贝钩子",
        copied: "已拷贝",
        antigravityNote: "Antigravity 不保留此 App 可读取的记录，因此它的一行只显示是否已打开。")

    static let zhTW = NotchAgentStatusStrings(
        waitingFormat: "%@ 個待處理",
        moreFormat: "另外 %@ 個",
        appOpen: "App 已開啟",
        lastRunFormat: "上次執行 %@",
        noSessions: "尚無工作階段",
        installed: "已安裝",
        notInstalled: "未安裝",
        notRunning: "未執行",
        untitled: "未命名的工作階段",
        permissionToolFormat: "請求執行 %@ 的權限",
        permission: "請求權限",
        question: "有問題要問你",
        input: "等待你的輸入",
        needsYouChip: "需要你",
        doneFormat: "%@完成",
        stoppedChip: "已停止",
        working: "工作中",
        open: "打開",
        dismiss: "關閉",
        needsYouFormat: "%@ 需要你",
        stoppedFormat: "%@ 因錯誤停止",
        layoutTitle: "頁面顯示",
        layoutStatus: "代理狀態",
        layoutCards: "用量卡片",
        layoutHint: "代理狀態會列出 Claude、ChatGPT、OpenCode 與 Antigravity 目前各自在做什麼。用量卡片會顯示花費、模型與記錄。",
        needsYouAlert: "Claude Code 需要你時",
        alertSound: "播放提示聲",
        skipFrontmost: "其 App 在最前方時除外",
        hooksTitle: "Claude Code 掛鉤",
        hooksReady: "已設定。工作階段完成或需要你時，Claude Code 會通知 Dynamic Island。",
        hooksPartial: "部分已設定。請再次複製掛鉤並取代舊的。",
        hooksMissing: "未設定。頁面仍會顯示進行中的工作階段，但不會顯示何時完成或需要你。",
        hooksHelp: "將它們加入 ~/.claude/settings.json 的 hooks。它們只會傳給此 App 每個工作階段的 ID、檔案夾、標題與狀態。",
        copyHooks: "複製掛鉤",
        copied: "已複製",
        antigravityNote: "Antigravity 沒有此 App 可讀取的記錄，因此它的列只會顯示是否已開啟。")

    static let zhHK = NotchAgentStatusStrings(
        waitingFormat: "%@ 個待處理",
        moreFormat: "另外 %@ 個",
        appOpen: "App 已開啟",
        lastRunFormat: "上次執行 %@",
        noSessions: "尚未有工作階段",
        installed: "已安裝",
        notInstalled: "未安裝",
        notRunning: "未執行",
        untitled: "未命名的工作階段",
        permissionToolFormat: "要求執行 %@ 的權限",
        permission: "要求權限",
        question: "有問題要問你",
        input: "等待你的輸入",
        needsYouChip: "需要你",
        doneFormat: "%@完成",
        stoppedChip: "已停止",
        working: "工作中",
        open: "打開",
        dismiss: "關閉",
        needsYouFormat: "%@ 需要你",
        stoppedFormat: "%@ 因錯誤停止",
        layoutTitle: "頁面顯示",
        layoutStatus: "代理狀態",
        layoutCards: "用量卡",
        layoutHint: "代理狀態會列出 Claude、ChatGPT、OpenCode 及 Antigravity 現正各自在做甚麼。用量卡會顯示花費、模型及記錄。",
        needsYouAlert: "Claude Code 需要你時",
        alertSound: "播放提示聲",
        skipFrontmost: "其 App 在最前面時除外",
        hooksTitle: "Claude Code 掛鈎",
        hooksReady: "已設定。工作階段完成或需要你時，Claude Code 會通知 Dynamic Island。",
        hooksPartial: "部分已設定。請再次複製掛鈎並取代舊的。",
        hooksMissing: "未設定。頁面仍會顯示進行中的工作階段，但不會顯示何時完成或需要你。",
        hooksHelp: "將它們加入 ~/.claude/settings.json 的 hooks。它們只會傳給此 App 每個工作階段的 ID、檔案夾、標題及狀態。",
        copyHooks: "複製掛鈎",
        copied: "已複製",
        antigravityNote: "Antigravity 沒有此 App 可讀取的記錄，因此它的一行只會顯示是否已開啟。")
}
