public extension Vocabulary {
    /// The text a new phrases file starts with: a few verbs and sites that show the file's shape and work
    /// on any Mac.
    static let starter = """
    # Argonaut phrases. A phrase is a verb, then a target, then an optional query,
    # such as `go te china trade`. Save this file and Argonaut reloads it.

    # Verbs say how to open something. `takes` names the collection of targets a
    # verb works on. `open` and `query` are templates: `{url}` is a target's field,
    # and `{q}` is the query.
    [verbs.go]
    title   = "Open"
    takes   = "sites"
    open    = "{url}"
    query   = "{search}"
    default = true  # so a site typed on its own, like `te`, opens with this verb

    [verbs.sf]
    title = "Safari"
    takes = "sites"
    open  = "{url}"
    query = "{search}"
    with  = "Safari"

    [verbs.g]
    title = "Google"
    query = "https://www.google.com/search?q={q}"

    [verbs.dl]
    title = "Downloads"
    open  = "~/Downloads"

    # `app fire` opens Firefox: `apps` finds an installed app by the start of its name.
    [verbs.app]
    title = "App"
    apps  = true

    # Targets say what to open. Add one and every verb that takes sites can open it.
    [sites]
    gh = { title = "GitHub", url = "https://github.com", search = "https://github.com/search?q={q}" }
    hn = { title = "Hacker News", url = "https://news.ycombinator.com", search = "https://hn.algolia.com/?q={q}" }
    te = { title = "Economist", url = "https://www.economist.com", search = "https://www.economist.com/search?q={q}" }

    # A target with long fields can have a table of its own.
    [sites.yt]
    title  = "YouTube"
    url    = "https://www.youtube.com"
    search = "https://www.youtube.com/results?search_query={q}"
    """
}
