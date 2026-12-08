// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Vorssaint

/// Words for the alert volume control: the macOS level that notification
/// banners and alert beeps play at, beside the system volume in the mixer.
struct AlertVolumeStrings {
    /// The slider's name, the Command Bar row and the settings search entry.
    let title: String
    let mute: String
    let unmute: String
    /// What the level covers, and where apps with their own sounds are set.
    let tooltip: String
    let mutedHUD: String
    let unmutedHUD: String
    let shortcutToggle: String
    let shortcutCaption: String
    /// Extra words the Command Bar matches, separated by spaces.
    let keywords: String
    let unavailable: String
    let menuBarToggle: String
    let menuBarCaption: String

    static func localized(_ language: AppLanguage) -> AlertVolumeStrings {
        switch language {
        case .enUS:
            return .init(
                title: "Alert volume",
                mute: "Mute alert sounds",
                unmute: "Unmute alert sounds",
                tooltip: "Notification and alert sounds. Music and other app audio keep their volume. Apps that play their own sounds, such as Slack or Discord, have their own row in the Volume mixer.",
                mutedHUD: "Alert sounds muted",
                unmutedHUD: "Alert sounds on",
                shortcutToggle: "Shortcut to mute alert sounds",
                shortcutCaption: "Mutes notification and alert sounds, then brings back the earlier level.",
                keywords: "notification notifications sound alert beep",
                unavailable: "Couldn’t change the alert volume",
                menuBarToggle: "Show a bell in the menu bar",
                menuBarCaption: "Click it to mute alert sounds or bring them back.")
        case .ptBR:
            return .init(
                title: "Volume de alerta",
                mute: "Silenciar sons de alerta",
                unmute: "Reativar sons de alerta",
                tooltip: "Sons de notificações e alertas. Músicas e o áudio de outros apps mantêm o volume. Apps que tocam os próprios sons, como Slack ou Discord, têm a própria linha no Mixer de volume.",
                mutedHUD: "Sons de alerta silenciados",
                unmutedHUD: "Sons de alerta ativados",
                shortcutToggle: "Atalho para silenciar sons de alerta",
                shortcutCaption: "Silencia os sons de notificações e alertas e depois restaura o nível anterior.",
                keywords: "notificação notificações som alerta aviso bipe",
                unavailable: "Não foi possível alterar o volume de alerta",
                menuBarToggle: "Mostrar um sino na barra de menus",
                menuBarCaption: "Clique nele para silenciar os sons de alerta ou reativá-los.")
        case .tr:
            return .init(
                title: "Uyarı ses düzeyi",
                mute: "Uyarı seslerini kapat",
                unmute: "Uyarı seslerini aç",
                tooltip: "Bildirim ve uyarı sesleri. Müzik ve diğer uygulamaların sesi aynı düzeyde kalır. Slack veya Discord gibi kendi seslerini çalan uygulamaların Ses mikserinde kendi satırı vardır.",
                mutedHUD: "Uyarı sesleri kapalı",
                unmutedHUD: "Uyarı sesleri açık",
                shortcutToggle: "Uyarı seslerini kapatma kısayolu",
                shortcutCaption: "Bildirim ve uyarı seslerini kapatır, sonra önceki düzeyi geri getirir.",
                keywords: "bildirim bildirimler ses uyarı bip",
                unavailable: "Uyarı ses düzeyi değiştirilemedi",
                menuBarToggle: "Menü çubuğunda zil göster",
                menuBarCaption: "Uyarı seslerini kapatmak veya geri açmak için tıklayın.")
        case .ru:
            return .init(
                title: "Громкость предупреждений",
                mute: "Выключить звуки предупреждений",
                unmute: "Включить звуки предупреждений",
                tooltip: "Звуки уведомлений и предупреждений. Музыка и звук других приложений остаются на прежней громкости. У приложений со своими звуками, например Slack или Discord, есть своя строка в микшере громкости.",
                mutedHUD: "Звуки предупреждений выключены",
                unmutedHUD: "Звуки предупреждений включены",
                shortcutToggle: "Сочетание клавиш для выключения звуков предупреждений",
                shortcutCaption: "Выключает звуки уведомлений и предупреждений, а затем возвращает прежний уровень.",
                keywords: "уведомление уведомления звук предупреждение сигнал",
                unavailable: "Не удалось изменить громкость предупреждений",
                menuBarToggle: "Показывать колокольчик в строке меню",
                menuBarCaption: "Нажмите, чтобы выключить или снова включить звуки предупреждений.")
        case .es:
            return .init(
                title: "Volumen de alertas",
                mute: "Silenciar sonidos de alerta",
                unmute: "Activar sonidos de alerta",
                tooltip: "Sonidos de notificaciones y alertas. La música y el audio de otras apps mantienen su volumen. Las apps que reproducen sus propios sonidos, como Slack o Discord, tienen su propia fila en el Mezclador de volumen.",
                mutedHUD: "Sonidos de alerta silenciados",
                unmutedHUD: "Sonidos de alerta activados",
                shortcutToggle: "Atajo para silenciar los sonidos de alerta",
                shortcutCaption: "Silencia los sonidos de notificaciones y alertas, y después recupera el nivel anterior.",
                keywords: "notificación notificaciones sonido alerta aviso pitido",
                unavailable: "No se pudo cambiar el volumen de alertas",
                menuBarToggle: "Mostrar una campana en la barra de menús",
                menuBarCaption: "Haz clic en ella para silenciar los sonidos de alerta o volver a activarlos.")
        case .sk:
            return .init(
                title: "Hlasitosť upozornení",
                mute: "Stlmiť zvuky upozornení",
                unmute: "Zapnúť zvuky upozornení",
                tooltip: "Zvuky hlásení a upozornení. Hudba a zvuk ostatných aplikácií si ponechajú hlasitosť. Aplikácie s vlastnými zvukmi, napríklad Slack alebo Discord, majú vlastný riadok v Mixéri hlasitosti.",
                mutedHUD: "Zvuky upozornení stlmené",
                unmutedHUD: "Zvuky upozornení zapnuté",
                shortcutToggle: "Skratka na stlmenie zvukov upozornení",
                shortcutCaption: "Stlmí zvuky hlásení a upozornení a potom vráti predchádzajúcu úroveň.",
                keywords: "hlásenie hlásenia zvuk upozornenie pípnutie",
                unavailable: "Hlasitosť upozornení sa nepodarilo zmeniť",
                menuBarToggle: "Zobraziť zvonček na lište menu",
                menuBarCaption: "Kliknutím stlmíte zvuky upozornení alebo ich znova zapnete.")
        case .de:
            return .init(
                title: "Hinweislautstärke",
                mute: "Hinweistöne stummschalten",
                unmute: "Hinweistöne einschalten",
                tooltip: "Töne von Mitteilungen und Hinweisen. Musik und der Ton anderer Apps behalten ihre Lautstärke. Apps mit eigenen Tönen wie Slack oder Discord haben ihre eigene Zeile im Lautstärkemixer.",
                mutedHUD: "Hinweistöne stumm",
                unmutedHUD: "Hinweistöne an",
                shortcutToggle: "Kurzbefehl zum Stummschalten der Hinweistöne",
                shortcutCaption: "Schaltet Mitteilungs- und Hinweistöne stumm und stellt danach die vorherige Lautstärke wieder her.",
                keywords: "Mitteilung Mitteilungen Benachrichtigung Ton Hinweis Warnton Signalton",
                unavailable: "Die Hinweislautstärke konnte nicht geändert werden",
                menuBarToggle: "Glocke in der Menüleiste anzeigen",
                menuBarCaption: "Klicken, um Hinweistöne stummzuschalten oder wieder einzuschalten.")
        case .fr:
            return .init(
                title: "Volume des alertes",
                mute: "Couper les sons d’alerte",
                unmute: "Rétablir les sons d’alerte",
                tooltip: "Sons des notifications et des alertes. La musique et le son des autres apps gardent leur volume. Les apps qui jouent leurs propres sons, comme Slack ou Discord, ont leur propre ligne dans le Mélangeur de volume.",
                mutedHUD: "Sons d’alerte coupés",
                unmutedHUD: "Sons d’alerte activés",
                shortcutToggle: "Raccourci pour couper les sons d’alerte",
                shortcutCaption: "Coupe les sons des notifications et des alertes, puis rétablit le niveau précédent.",
                keywords: "notification notifications son alerte bip",
                unavailable: "Impossible de modifier le volume des alertes",
                menuBarToggle: "Afficher une cloche dans la barre des menus",
                menuBarCaption: "Cliquez dessus pour couper les sons d’alerte ou les rétablir.")
        case .it:
            return .init(
                title: "Volume avvisi",
                mute: "Silenzia i suoni di avviso",
                unmute: "Riattiva i suoni di avviso",
                tooltip: "Suoni di notifiche e avvisi. La musica e l’audio delle altre app mantengono il loro volume. Le app che riproducono suoni propri, come Slack o Discord, hanno una propria riga nel Mixer del volume.",
                mutedHUD: "Suoni di avviso silenziati",
                unmutedHUD: "Suoni di avviso attivi",
                shortcutToggle: "Abbreviazione per silenziare i suoni di avviso",
                shortcutCaption: "Silenzia i suoni di notifiche e avvisi, poi ripristina il livello precedente.",
                keywords: "notifica notifiche suono avviso bip",
                unavailable: "Impossibile modificare il volume avvisi",
                menuBarToggle: "Mostra una campanella nella barra dei menu",
                menuBarCaption: "Fai clic per silenziare i suoni di avviso o riattivarli.")
        case .ja:
            return .init(
                title: "通知音の音量",
                mute: "通知音を消音",
                unmute: "通知音の消音を解除",
                tooltip: "通知とアラートのサウンドです。音楽やほかのアプリの音量は変わりません。Slack や Discord など独自のサウンドを鳴らすアプリは、音量ミキサーのそれぞれの行で調整します。",
                mutedHUD: "通知音を消音しました",
                unmutedHUD: "通知音がオン",
                shortcutToggle: "通知音を消音するショートカット",
                shortcutCaption: "通知とアラートのサウンドを消音し、解除すると以前の音量に戻します。",
                keywords: "通知 サウンド アラート 警告音 ビープ",
                unavailable: "通知音の音量を変更できませんでした",
                menuBarToggle: "メニューバーにベルを表示",
                menuBarCaption: "クリックすると通知音を消音したり、元に戻したりできます。")
        case .ko:
            return .init(
                title: "알림 음량",
                mute: "알림 소리 음소거",
                unmute: "알림 소리 음소거 해제",
                tooltip: "알림 및 경고 소리입니다. 음악과 다른 앱의 소리는 음량이 그대로 유지됩니다. Slack이나 Discord처럼 자체 소리를 재생하는 앱은 볼륨 믹서에 자체 행이 있습니다.",
                mutedHUD: "알림 소리 음소거됨",
                unmutedHUD: "알림 소리 켜짐",
                shortcutToggle: "알림 소리 음소거 단축키",
                shortcutCaption: "알림 및 경고 소리를 음소거하고, 해제하면 이전 음량으로 되돌립니다.",
                keywords: "알림 소리 경고 경고음 비프",
                unavailable: "알림 음량을 변경할 수 없습니다",
                menuBarToggle: "메뉴 막대에 종 아이콘 표시",
                menuBarCaption: "클릭하면 알림 소리를 음소거하거나 다시 켭니다.")
        case .uk:
            return .init(
                title: "Гучність попереджень",
                mute: "Вимкнути звуки попереджень",
                unmute: "Увімкнути звуки попереджень",
                tooltip: "Звуки сповіщень і попереджень. Музика та звук інших програм зберігають свою гучність. Програми з власними звуками, як-от Slack чи Discord, мають свій рядок у мікшері гучності.",
                mutedHUD: "Звуки попереджень вимкнено",
                unmutedHUD: "Звуки попереджень увімкнено",
                shortcutToggle: "Клавіатурне скорочення для вимкнення звуків попереджень",
                shortcutCaption: "Вимикає звуки сповіщень і попереджень, а потім повертає попередній рівень.",
                keywords: "сповіщення звук попередження сигнал",
                unavailable: "Не вдалося змінити гучність попереджень",
                menuBarToggle: "Показувати дзвіночок у рядку меню",
                menuBarCaption: "Натисніть, щоб вимкнути або знову ввімкнути звуки попереджень.")
        case .zhHans:
            return .init(
                title: "提醒音量",
                mute: "将提醒声音静音",
                unmute: "取消提醒声音静音",
                tooltip: "通知和提醒的声音。音乐和其他 App 的音量保持不变。Slack、Discord 等自行播放声音的 App 在音量混音器中有各自的一行。",
                mutedHUD: "提醒声音已静音",
                unmutedHUD: "提醒声音已开启",
                shortcutToggle: "将提醒声音静音的快捷键",
                shortcutCaption: "将通知和提醒声音静音，取消后恢复之前的音量。",
                keywords: "通知 声音 提醒 提示音 哔声",
                unavailable: "无法更改提醒音量",
                menuBarToggle: "在菜单栏中显示铃铛",
                menuBarCaption: "点按铃铛可将提醒声音静音或恢复。")
        case .zhTW:
            return .init(
                title: "提示音量",
                mute: "將提示聲音設為靜音",
                unmute: "取消提示聲音靜音",
                tooltip: "通知與提示的聲音。音樂與其他 App 的音量維持不變。Slack、Discord 等自行播放聲音的 App 在音量混音器中有各自的一列。",
                mutedHUD: "提示聲音已靜音",
                unmutedHUD: "提示聲音已開啟",
                shortcutToggle: "將提示聲音設為靜音的快速鍵",
                shortcutCaption: "將通知與提示聲音設為靜音，取消後回復先前的音量。",
                keywords: "通知 聲音 提示 提示音 嗶聲",
                unavailable: "無法更改提示音量",
                menuBarToggle: "在選單列中顯示鈴鐺",
                menuBarCaption: "按一下鈴鐺可將提示聲音設為靜音或回復。")
        case .zhHK:
            return .init(
                title: "提示音量",
                mute: "將提示聲音設為靜音",
                unmute: "取消提示聲音靜音",
                tooltip: "通知和提示的聲音。音樂和其他 App 的音量維持不變。Slack、Discord 等自行播放聲音的 App 在音量混音器中有各自的一行。",
                mutedHUD: "提示聲音已靜音",
                unmutedHUD: "提示聲音已開啟",
                shortcutToggle: "將提示聲音設為靜音的快速鍵",
                shortcutCaption: "將通知和提示聲音設為靜音，取消後還原先前的音量。",
                keywords: "通知 聲音 提示 提示音 嗶聲",
                unavailable: "無法更改提示音量",
                menuBarToggle: "在選單列中顯示鈴鐺",
                menuBarCaption: "按一下鈴鐺可將提示聲音設為靜音或還原。")
        }
    }
}
