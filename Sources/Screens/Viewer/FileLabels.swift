import Foundation

func folderSymbol(open: Bool) -> String {
    if open { return "folder-open" }
    return "folder"
}

/// The second line of a search result, unless Settings hides folders.
func folderDetail(_ path: String, shown: Bool) -> String {
    if shown { return (path as NSString).deletingLastPathComponent }
    return ""
}

/// One icon per file kind, shared by the tree, search results and tabs.
func fileSymbol(_ path: String) -> String {
    switch (path as NSString).pathExtension.lowercased() {
    case "json", "yml", "yaml", "toml": return "data-object"
    case "ts", "tsx", "js", "jsx", "swift", "py", "go", "rs", "css", "html", "sh", "sql": return "code"
    default: return "description"
    }
}
