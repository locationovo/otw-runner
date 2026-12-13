#import "L10n.h"

static NSDictionary *tableFor(AppLanguage lang) {
    if (lang == AppLanguageEN) {
        return @{
            @"settings": @"Settings",
            @"done": @"Done",
            @"cancel": @"Cancel",
            @"aspect": @"Screen Aspect",
            @"aspect_original": @"Original",
            @"aspect_4x3": @"4:3",
            @"aspect_fill": @"Fill",
            @"language": @"Language",
            @"lang_zh": @"中文",
            @"lang_en": @"EN",
            @"show_controls": @"Show Controls",
            @"edit_controls": @"Edit Controls Layout",
            @"reload_controls": @"Reload Controls",
            @"reset_controls": @"Reset Controls Layout",
            @"reset": @"Reset Settings",
            @"hint_html": @"Edit Documents/controls.html in Files app to customize the on-screen controls. Tap Reload Controls after editing.",
            @"confirm_reset_controls_title": @"Reset controls layout?",
            @"confirm_reset_controls_msg": @"This deletes Documents/controls.json and restores the built-in layout.",
            @"confirm_reset_title": @"Reset all settings?",
            @"confirm_reset_msg": @"Aspect, language, and controls visibility will be restored to defaults.",
            @"no_rom_title": @"No ROM found.",
            @"no_rom_body": @"Use Files app (On My iPhone -> OTW Runner) or Finder file sharing to place Of The World.gbc into the Documents folder, then relaunch.",
            @"official_download": @"Official download",
            @"rom_failed": @"Failed to load ROM",
        };
    }
    return @{
        @"settings": @"设置",
        @"done": @"完成",
        @"cancel": @"取消",
        @"aspect": @"屏幕比例",
        @"aspect_original": @"原生",
        @"aspect_4x3": @"4:3",
        @"aspect_fill": @"填满",
        @"language": @"语言",
        @"lang_zh": @"中文",
        @"lang_en": @"EN",
        @"show_controls": @"显示控件",
        @"edit_controls": @"编辑控件布局",
        @"reload_controls": @"重新加载控件",
        @"reset_controls": @"重置控件布局",
        @"reset": @"重置设置",
        @"hint_html": @"用「文件」App 编辑 Documents/controls.html 可自定义屏幕控件，改完点「重新加载控件」即可生效。",
        @"confirm_reset_controls_title": @"重置控件布局？",
        @"confirm_reset_controls_msg": @"将删除 Documents/controls.json 并恢复内置布局。",
        @"confirm_reset_title": @"重置全部设置？",
        @"confirm_reset_msg": @"屏幕比例、语言和控件显示将恢复为默认值。",
        @"no_rom_title": @"未找到 ROM。",
        @"no_rom_body": @"请用「文件」App（我的 iPhone -> OTW Runner）或 Finder 文件共享，将 Of The World.gbc 放入 Documents 目录后重启 App。",
        @"official_download": @"官方下载",
        @"rom_failed": @"ROM 加载失败",
    };
}

NSString *L(NSString *key) {
    NSDictionary *t = tableFor([Settings shared].language);
    return t[key] ?: key;
}
