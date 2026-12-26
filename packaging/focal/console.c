#define _GNU_SOURCE
#include <stdio.h>
#include <dlfcn.h>
#include <webkit2/webkit2.h>
static void result(GObject *object,GAsyncResult *async,gpointer data) {
    GError *error=NULL;
    WebKitJavascriptResult *r=webkit_web_view_run_javascript_finish(WEBKIT_WEB_VIEW(object),async,&error);
    if (!r) { g_print("JS error: %s\n", error->message); return; }
    char *s=jsc_value_to_string(webkit_javascript_result_get_js_value(r));
    g_print("DOM: %s\n",s);
    g_free(s);
    webkit_javascript_result_unref(r);
}
static gboolean inspect(gpointer p) {
    g_print("inspect\n");
    webkit_web_view_run_javascript(p,"JSON.stringify([location.href,document.readyState,document.title,document.body?.innerText?.slice(0,300),document.scripts.length,typeof window.__TAURI_INTERNALS__,typeof window.ipc,window.errs,document.documentElement.outerHTML.slice(0,250)])",NULL,result,NULL);
    return G_SOURCE_REMOVE;
}
static void state(WebKitWebView *v,WebKitLoadEvent e,gpointer p){
    g_print("load state %d %s\n",e,webkit_web_view_get_uri(v));
}
static void done(WebKitWebResource *r,gpointer data){
   g_print("finished %s\n",webkit_web_resource_get_uri(r));
}
static void resource(WebKitWebView *v,WebKitWebResource *r,WebKitURIRequest *req,gpointer data){
   g_print("start %s\n",webkit_uri_request_get_uri(req));
   g_signal_connect(r,"finished",G_CALLBACK(done),NULL);
}
void webkit_web_view_load_uri(WebKitWebView *view, const char *uri) {
    setbuf(stdout,NULL);
    void (*load)(WebKitWebView *, const char *) = dlsym(RTLD_NEXT, "webkit_web_view_load_uri");
    webkit_settings_set_enable_write_console_messages_to_stdout(webkit_web_view_get_settings(view), TRUE);
    g_print("Loading %s\n", uri);
    WebKitUserScript *script=webkit_user_script_new("window.errs=[]; addEventListener('error',e=>window.errs.push(String(e.message||e.target?.src)+' '+e.filename+':'+e.lineno),true); addEventListener('unhandledrejection',e=>window.errs.push(String(e.reason)))", WEBKIT_USER_CONTENT_INJECT_TOP_FRAME,WEBKIT_USER_SCRIPT_INJECT_AT_DOCUMENT_START,NULL,NULL);
    webkit_user_content_manager_add_script(webkit_web_view_get_user_content_manager(view),script);
    g_signal_connect(view,"load-changed",G_CALLBACK(state),NULL);
    g_signal_connect(view,"resource-load-started",G_CALLBACK(resource),NULL);
    g_timeout_add_seconds(2,inspect,g_object_ref(view));
    g_timeout_add_seconds(9,inspect,g_object_ref(view));
    load(view, uri);
}

void webkit_uri_scheme_response_set_http_headers(WebKitURISchemeResponse *r,SoupMessageHeaders *h){
 if (!getenv("TEST_SKIP")) {
    void (*set)(WebKitURISchemeResponse*,SoupMessageHeaders*)=dlsym(RTLD_NEXT,"webkit_uri_scheme_response_set_http_headers");
    set(r,h);
 }
}
