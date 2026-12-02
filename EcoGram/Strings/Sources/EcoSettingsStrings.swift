import Foundation

public struct EcoSettingsStrings {
    public enum Key: CaseIterable {
        case interfaceHeader
        case mediaHeader
        case profile
        case experiments
        case tabs
        case folders
        case chatList
        case stories
        case messages
        case photos
        case stickers
        case roundVideos
        case calls
        case translation
        case other
        case profileHeader
        case showProfileId
        case showDataCenter
        case showCreationDate
        case showCreationDateFooter
        case showRegistrationDate
        case showRegistrationDateFooter
        case hidePhoneInSettings
        case hidePhoneInSettingsFooter
        case accountColorsHeader
        case accountColorsFooter
        case profileV2
        case profileV2Footer
        case islandStyleHeader
        case islandStyleEcogram
        case islandStyleTelegram
        case islandStyleFooter
        case hideTabBar
        case showTabNames
        case wideTabBar
        case wideTabBarFooter
        case tabBarSearch
        case compactFolderNames
        case allChatsHidden
        case rememberLastFolder
        case rememberLastFolderFooter
        case allChatsTitleHeader
        case allChatsTitleDefault
        case allChatsTitleShort
        case allChatsTitleLong
        case compactChatList
        case disableChatSwipeOptions
        case disableDeleteChatSwipeOption
        case chatListLinesHeader
        case chatListLinesOne
        case chatListLinesTwo
        case chatListLinesThree
        case hideStories
        case warnOnStoriesOpen
        case storyStealthMode
        case storyStealthModeFooter
        case disableSwipeToRecordStory
        case secondsInMessages
        case wideChannelPosts
        case compactReactions
        case disableDeletionEffect
        case disableSendAsButton
        case hideRecordingButton
        case sendWithReturnKey
        case hideChannelBottomButton
        case disableScrollToNextChannel
        case disableScrollToNextTopic
        case doubleTapHeader
        case doubleTapDefault
        case doubleTapNone
        case doubleTapEdit
        case sendLargePhotos
        case sendLargePhotosFooter
        case photoQualityHeader
        case photoQualityFooter
        case stickerSizeHeader
        case stickerTimestamp
        case forceEmojiTab
        case defaultEmojisFirst
        case defaultEmojisFirstFooter
        case roundVideosRearCamera
        case confirmCalls
        case confirmCallsFooter
        case forceBuiltInMicrophone
        case forceBuiltInMicrophoneFooter
        case quickTranslateButton
        case translationServiceHeader
        case translationServiceTelegram
        case translationServiceGoogle
        case translationServiceSystem
        case translationServiceFooter
        case disableGalleryCamera
        case disableGalleryCameraPreview
        case combinedMediaViewer
        case videoControlsInFooter
        case hideAccountInNotifications
        case uploadSpeedBoost
        case downloadBoostHeader
        case downloadBoostNone
        case downloadBoostMedium
        case downloadBoostMaximum
        case downloadBoostFooter
        case pipSwipeHeader
        case pipSwipeUp
        case pipSwipeDown
        case pipSwipeNone
    }

    private static let table: [Key: (en: String, ru: String, ja: String)] = [
        .interfaceHeader: ("INTERFACE", "ИНТЕРФЕЙС", "インターフェース"),
        .mediaHeader: ("MEDIA AND CALLS", "МЕДИА И ЗВОНКИ", "メディアと通話"),
        .profile: ("Profile", "Профиль", "プロフィール"),
        .experiments: ("Experiments", "Эксперименты", "実験的機能"),
        .tabs: ("Tabs", "Вкладки", "タブ"),
        .folders: ("Chat Folders", "Папки с чатами", "チャットフォルダ"),
        .chatList: ("Chat List", "Список чатов", "チャットリスト"),
        .stories: ("Stories", "Истории", "ストーリー"),
        .messages: ("Messages", "Сообщения", "メッセージ"),
        .photos: ("Photos", "Фотографии", "写真"),
        .stickers: ("Stickers and Emoji", "Стикеры и эмодзи", "ステッカーと絵文字"),
        .roundVideos: ("Video Messages", "Видеосообщения", "ビデオメッセージ"),
        .calls: ("Voice and Calls", "Голос и звонки", "音声と通話"),
        .translation: ("Translation", "Перевод", "翻訳"),
        .other: ("Other", "Другое", "その他"),
        .profileHeader: ("PROFILE", "ПРОФИЛЬ", "プロフィール"),
        .showProfileId: ("Show ID", "Показывать ID", "IDを表示"),
        .showDataCenter: ("Show Data Center", "Показывать дата-центр", "データセンターを表示"),
        .showCreationDate: ("Show Chat Creation Date", "Показывать дату создания чата", "チャットの作成日を表示"),
        .showCreationDateFooter: ("The creation date may be unknown for some chats.", "У некоторых чатов дата создания может быть неизвестна.", "一部のチャットでは作成日が不明な場合があります。"),
        .showRegistrationDate: ("Show Registration Date", "Показывать дату регистрации", "登録日を表示"),
        .showRegistrationDateFooter: ("Shown when Telegram provides it for the account.", "Показывается, если Telegram сообщает её для аккаунта.", "Telegramが提供している場合に表示されます。"),
        .hidePhoneInSettings: ("Hide Phone in Settings", "Скрыть номер в настройках", "設定で電話番号を隠す"),
        .hidePhoneInSettingsFooter: ("Only hides your number in the settings screen. To hide it from others, use Privacy and Security.", "Скрывает номер только на экране настроек. Чтобы скрыть его от других, откройте «Конфиденциальность».", "設定画面でのみ番号を隠します。他の人から隠すにはプライバシーとセキュリティを使用してください。"),
        .accountColorsHeader: ("NAME AND PROFILE COLORS", "ЦВЕТА ИМЁН И ПРОФИЛЕЙ", "名前とプロフィールの色"),
        .accountColorsFooter: ("Saturation of name and profile colors across the app.", "Насыщенность цветов имён и профилей во всём приложении.", "アプリ全体の名前とプロフィールの色の彩度です。"),
        .profileV2: ("New Profile Screen", "Новый экран профиля", "新しいプロフィール画面"),
        .profileV2Footer: ("Telegram's redesigned profile page. It is still in development and may be unstable.", "Обновлённая страница профиля Telegram. Она ещё в разработке и может работать нестабильно.", "Telegramの新しいプロフィールページです。開発中のため不安定な場合があります。"),
        .islandStyleHeader: ("DYNAMIC ISLAND EFFECT", "ЭФФЕКТ DYNAMIC ISLAND", "DYNAMIC ISLAND効果"),
        .islandStyleEcogram: ("ecoGram", "ecoGram", "ecoGram"),
        .islandStyleTelegram: ("Telegram", "Telegram", "Telegram"),
        .islandStyleFooter: ("How the profile photo flows into the top of the screen on iPhones without the Dynamic Island.", "Как аватарка втягивается в верх экрана на iPhone без Dynamic Island.", "Dynamic IslandのないiPhoneでプロフィール写真が画面上部へ吸い込まれる方法です。"),
        .hideTabBar: ("Hide Tab Bar", "Скрыть панель вкладок", "タブバーを隠す"),
        .showTabNames: ("Show Tab Names", "Показывать названия вкладок", "タブ名を表示"),
        .wideTabBar: ("Wide Tab Bar", "Широкая панель вкладок", "ワイドタブバー"),
        .wideTabBarFooter: ("Keeps the full width of the tab bar when some tabs are hidden.", "Панель вкладок остаётся во всю ширину, даже если часть вкладок скрыта.", "一部のタブを隠してもタブバーの幅を維持します。"),
        .tabBarSearch: ("Search Button", "Кнопка поиска", "検索ボタン"),
        .compactFolderNames: ("Compact Folder Names", "Компактные названия папок", "フォルダ名をコンパクトに"),
        .allChatsHidden: ("Hide \"All Chats\"", "Скрыть «Все чаты»", "「すべてのチャット」を隠す"),
        .rememberLastFolder: ("Open Last Folder", "Открывать последнюю папку", "最後のフォルダを開く"),
        .rememberLastFolderFooter: ("ecoGram opens the last used folder after a restart or account switch.", "ecoGram откроет последнюю папку после перезапуска или смены аккаунта.", "再起動やアカウント切り替え後に最後のフォルダを開きます。"),
        .allChatsTitleHeader: ("\"ALL CHATS\" TITLE", "НАЗВАНИЕ «ВСЕ ЧАТЫ»", "「すべてのチャット」の名前"),
        .allChatsTitleDefault: ("Default", "По умолчанию", "デフォルト"),
        .allChatsTitleShort: ("Short", "Короткое", "短い"),
        .allChatsTitleLong: ("Long", "Длинное", "長い"),
        .compactChatList: ("Compact Chat List", "Компактный список чатов", "コンパクトなチャットリスト"),
        .disableChatSwipeOptions: ("Disable Swipe Actions", "Отключить действия по свайпу", "スワイプ操作を無効化"),
        .disableDeleteChatSwipeOption: ("Disable Swipe to Delete", "Отключить удаление свайпом", "スワイプで削除を無効化"),
        .chatListLinesHeader: ("MESSAGE PREVIEW", "ПРЕВЬЮ СООБЩЕНИЙ", "メッセージのプレビュー"),
        .chatListLinesOne: ("1 Line", "1 строка", "1行"),
        .chatListLinesTwo: ("2 Lines", "2 строки", "2行"),
        .chatListLinesThree: ("3 Lines", "3 строки", "3行"),
        .hideStories: ("Hide Stories", "Скрыть истории", "ストーリーを隠す"),
        .warnOnStoriesOpen: ("Ask Before Viewing", "Спрашивать перед просмотром", "表示前に確認"),
        .storyStealthMode: ("Stealth Mode", "Режим инкогнито", "ステルスモード"),
        .storyStealthModeFooter: ("Opens Telegram's stealth mode without Premium.", "Открывает режим инкогнито Telegram без Premium.", "PremiumなしでTelegramのステルスモードを使えます。"),
        .disableSwipeToRecordStory: ("Disable Swipe to Record", "Отключить свайп для записи", "スワイプで撮影を無効化"),
        .secondsInMessages: ("Seconds in Time", "Секунды во времени", "時刻に秒を表示"),
        .wideChannelPosts: ("Wide Channel Posts", "Широкие посты каналов", "チャンネル投稿を広く表示"),
        .compactReactions: ("Compact Reactions", "Компактные реакции", "コンパクトなリアクション"),
        .disableDeletionEffect: ("Disable Deletion Effect", "Отключить эффект удаления", "削除エフェクトを無効化"),
        .disableSendAsButton: ("Hide \"Send As\" Button", "Скрыть кнопку «Отправить от»", "「送信者」ボタンを隠す"),
        .hideRecordingButton: ("Hide Recording Button", "Скрыть кнопку записи", "録音ボタンを隠す"),
        .sendWithReturnKey: ("Send with Return Key", "Отправка клавишей «Ввод»", "Returnキーで送信"),
        .hideChannelBottomButton: ("Hide Channel Bottom Button", "Скрыть нижнюю кнопку канала", "チャンネル下部のボタンを隠す"),
        .disableScrollToNextChannel: ("Disable Swipe to Next Channel", "Отключить переход к следующему каналу", "次のチャンネルへのスワイプを無効化"),
        .disableScrollToNextTopic: ("Disable Swipe to Next Topic", "Отключить переход к следующей теме", "次のトピックへのスワイプを無効化"),
        .doubleTapHeader: ("DOUBLE TAP ON YOUR MESSAGE", "ДВОЙНОЕ НАЖАТИЕ НА СВОЁ СООБЩЕНИЕ", "自分のメッセージをダブルタップ"),
        .doubleTapDefault: ("Reaction", "Реакция", "リアクション"),
        .doubleTapNone: ("Nothing", "Ничего", "なし"),
        .doubleTapEdit: ("Edit", "Изменить", "編集"),
        .sendLargePhotos: ("Send HD Photos", "Отправлять фото в HD", "HD写真を送信"),
        .sendLargePhotosFooter: ("HD quality is selected by default when sending photos.", "При отправке фото HD выбирается по умолчанию.", "写真送信時にHDがデフォルトで選択されます。"),
        .photoQualityHeader: ("PHOTO QUALITY", "КАЧЕСТВО ФОТО", "写真の画質"),
        .photoQualityFooter: ("JPEG quality of sent photos and stories.", "Качество JPEG отправляемых фото и историй.", "送信する写真とストーリーのJPEG画質です。"),
        .stickerSizeHeader: ("STICKER SIZE", "РАЗМЕР СТИКЕРОВ", "ステッカーのサイズ"),
        .stickerTimestamp: ("Show Time on Stickers", "Время на стикерах", "ステッカーに時刻を表示"),
        .forceEmojiTab: ("Open Emoji Tab First", "Сначала вкладка эмодзи", "絵文字タブを先に開く"),
        .defaultEmojisFirst: ("Standard Emoji First", "Сначала обычные эмодзи", "標準の絵文字を先に"),
        .defaultEmojisFirstFooter: ("Shows standard emoji before custom ones in the emoji keyboard.", "Обычные эмодзи показываются перед кастомными.", "絵文字キーボードで標準の絵文字をカスタムより先に表示します。"),
        .roundVideosRearCamera: ("Start with Rear Camera", "Начинать с задней камеры", "背面カメラで開始"),
        .confirmCalls: ("Confirm Calls", "Подтверждать звонки", "通話を確認"),
        .confirmCallsFooter: ("ecoGram asks before starting a call.", "ecoGram спросит подтверждение перед звонком.", "通話を開始する前に確認します。"),
        .forceBuiltInMicrophone: ("Use Built-in Microphone", "Встроенный микрофон", "内蔵マイクを使用"),
        .forceBuiltInMicrophoneFooter: ("Records voice with the iPhone microphone even when headphones are connected.", "Голос записывается микрофоном iPhone, даже если подключены наушники.", "ヘッドフォン接続中でもiPhoneのマイクで録音します。"),
        .quickTranslateButton: ("Quick Translate Button", "Кнопка быстрого перевода", "クイック翻訳ボタン"),
        .translationServiceHeader: ("SERVICE", "СЕРВИС", "サービス"),
        .translationServiceTelegram: ("Telegram", "Telegram", "Telegram"),
        .translationServiceGoogle: ("Google", "Google", "Google"),
        .translationServiceSystem: ("System", "Системный", "システム"),
        .translationServiceFooter: ("If the selected service is unavailable, Telegram is used.", "Если выбранный сервис недоступен, используется Telegram.", "選択したサービスが使えない場合はTelegramを使用します。"),
        .disableGalleryCamera: ("Hide Camera in Gallery", "Скрыть камеру в галерее", "ギャラリーのカメラを隠す"),
        .disableGalleryCameraPreview: ("Disable Camera Preview", "Отключить превью камеры", "カメラのプレビューを無効化"),
        .combinedMediaViewer: ("Combined Media Viewer", "Общий просмотр медиа", "メディアをまとめて表示"),
        .videoControlsInFooter: ("Video Controls at Bottom", "Управление видео внизу", "動画の操作を下部に表示"),
        .hideAccountInNotifications: ("Hide Account in Notifications", "Скрыть аккаунт в уведомлениях", "通知でアカウントを隠す"),
        .uploadSpeedBoost: ("Upload Boost", "Ускорение загрузки", "アップロードの高速化"),
        .downloadBoostHeader: ("DOWNLOAD BOOST", "УСКОРЕНИЕ СКАЧИВАНИЯ", "ダウンロードの高速化"),
        .downloadBoostNone: ("Off", "Выключено", "オフ"),
        .downloadBoostMedium: ("Medium", "Среднее", "中"),
        .downloadBoostMaximum: ("Maximum", "Максимальное", "最大"),
        .downloadBoostFooter: ("More parallel connections and larger parts. If your network struggles, pick a lower level.", "Больше параллельных соединений и крупнее части файла. Если сеть не справляется, выберите уровень ниже.", "並列接続を増やし、ファイルの分割を大きくします。回線が不安定なら低い設定を選んでください。"),
        .pipSwipeHeader: ("SWIPE VIDEO TO PICTURE IN PICTURE", "СВАЙП ВИДЕО В «КАРТИНКУ В КАРТИНКЕ»", "スワイプでピクチャ・イン・ピクチャ"),
        .pipSwipeUp: ("Up", "Вверх", "上"),
        .pipSwipeDown: ("Down", "Вниз", "下"),
        .pipSwipeNone: ("Off", "Выключено", "オフ")
    ]

    private let strings: EcoStrings

    public init(languageCode: String) {
        self.strings = EcoStrings(languageCode: languageCode)
    }

    public var languageCode: String {
        return self.strings.languageCode
    }

    public func get(_ key: Key) -> String {
        guard let entry = EcoSettingsStrings.table[key] else {
            return ""
        }
        switch self.languageCode {
        case "ru":
            return entry.ru
        case "ja":
            return entry.ja
        default:
            return entry.en
        }
    }
}
