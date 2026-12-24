//! The allowlist of embedded public files.
const w = @import("kokow");

pub const files = [_]w.web.assets.File{
    file("/icon.svg", "image/svg+xml", @embedFile("icon_svg")),
    file("/icon-dark-32x32.png", "image/png", @embedFile("icon_dark")),
    file("/icon-light-32x32.png", "image/png", @embedFile("icon_light")),
    file("/apple-icon.png", "image/png", @embedFile("apple_icon")),
    file("/opengraph-image", "image/png", @embedFile("og_image")),
    file("/fonts/InterVariable.woff2", "font/woff2", @embedFile("font_sans")),
    file("/fonts/JetBrainsMono-Regular.woff2", "font/woff2", @embedFile("font_mono_legacy")),
    file("/fonts/JetBrainsMono-Variable.woff2", "font/woff2", @embedFile("font_mono")),
    file("/fonts/GeistPixel-Line.woff2", "font/woff2", @embedFile("font_pixel")),
    file("/assets/site.js", "text/javascript; charset=utf-8", @embedFile("site_js")),
    file("/assets/site.css", "text/css; charset=utf-8", @embedFile("site_css")),
};

fn file(path: []const u8, content_type: []const u8, bytes: []const u8) w.web.assets.File {
    return .{ .path = path, .content_type = content_type, .bytes = bytes, .cache = .revalidate };
}

pub const handler = w.web.assets.handler(&files);
