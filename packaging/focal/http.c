// Only the HTTP types used by Wry's custom protocol and cookie manager.
#include <libsoup/soup.h>

static void copy_field(const char *key, const char *value, gpointer dest) {
    soup_message_headers_append(dest, key, value);
}

SoupMessageHeaders *psams_headers_copy(SoupMessageHeaders *src) {
    SoupMessageHeaders *dest = soup_message_headers_new(soup_message_headers_get_headers_type(src));
    soup_message_headers_foreach(src, copy_field, dest);
    return dest;
}

// The Rust caller takes ownership of this newly allocated GDateTime.
GDateTime *psams_cookie_expires(SoupCookie *cookie) {
    SoupDate *date = soup_cookie_get_expires(cookie);
    return date ? g_date_time_new_from_unix_utc(soup_date_to_time_t(date)) : NULL;
}

void psams_set_expires(SoupCookie *cookie, GDateTime *date) {
    SoupDate *value = date ? soup_date_new_from_time_t(g_date_time_to_unix(date)) : NULL;
    soup_cookie_set_expires(cookie, value);
    if (value) soup_date_free(value);
}

// GLib introduced this error domain in 2.66. Wry only needs the quark.
GQuark g_uri_error_quark(void) {
    return g_quark_from_static_string("g-uri-quark");
}

// WebKitGTK 2.38 has no custom-scheme body API. Return the documented
// "no body" value for static requests. Tauri uses postMessage on Linux.
GInputStream *webkit_uri_scheme_request_get_http_body(gpointer request) {
    (void)request;
    return NULL;
}
