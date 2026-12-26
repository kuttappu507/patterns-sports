#define _GNU_SOURCE
#include <dlfcn.h>
#include <webkit2/webkit2.h>
void webkit_web_view_load_uri(WebKitWebView *view, const char *uri) {
    void (*load)(WebKitWebView *, const char *) = dlsym(RTLD_NEXT, "webkit_web_view_load_uri");
    webkit_settings_set_enable_write_console_messages_to_stdout(webkit_web_view_get_settings(view), TRUE);
    g_print("Loading %s\n", uri);
    load(view, uri);
}
