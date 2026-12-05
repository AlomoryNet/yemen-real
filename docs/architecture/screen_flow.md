# Screen Flow

Mermaid `flowchart TD` of GoRouter navigation for the Yemen Real Estate Portal.

```mermaid
flowchart TD
    %% === App Shell ===
    subgraph Shell["ShellRoute + AppThemeScope (brightness-keyed)"]
        direction TB
        ShellEntry[("App Entry<br/>main() â†’ ProviderScope")]
        Router["GoRouter<br/>observers: [SentryNavigatorObserver()]"]
        ShellEntry --> Router
    end

    %% === Auth Routes ===
    subgraph Auth["Auth (drawer/rail CTA only â€” never in app bar / bottom nav / map top bar)"]
        direction LR
        Login["/login<br/>(context.push â†’ context.go post-auth)"]
        Register["/register<br/>(loginâ†”register uses pushReplacement)"]
        Forgot["/forgot-password"]
        Callback["/auth-callback<br/>(type=recovery â†’ in-app new-password form)"]
        Login <--> Register
        Login --> Forgot
        Register --> Login
    end

    %% === Main Routes ===
    subgraph Main["Main Routes"]
        direction TB
        Home["/<br/>Home<br/>(inline search + category feeds + publisher CTA)"]
        Map["/map<br/>(full-screen map, floating header, list/map toggle)"]
        Detail["/property/{id}<br/>(top-level route â€” avoids ShellRoute push crash)"]
        AddEdit["/add-edit-property<br/>(location picker â†’ form â†’ repo save)"]
        LocPicker["/location-picker<br/>(deferred, full-screen map)"]
        Contract["/contract<br/>(preview + editor sheet)"]
        Favorites["/favorites"]
        Profile["/profile<br/>(pushed hierarchical page)"]
        MyProps["/my-properties<br/>(paginated owner listings)"]
        Settings["/settings<br/>(city toggle, currency, demo mode)"]
        SavedSearches["/saved-searches"]
        Notifications["/notifications"]
        RentalReq["/rental-requests<br/>(My Rental Requests)"]
        Admin["/admin<br/>(deferred, super-admin whitelist)"]
        SentryTest["/sentry-test-error<br/>(throws Exception for Sentry verification)"]
    end

    %% === Chrome by Breakpoint ===
    subgraph Chrome["Chrome (responsive)"]
        direction TB
        Desktop["Desktop >= 1100dp<br/>Expanded NavigationRail<br/>Home/Search/Map/Favorites + My properties/Requests/Profile + Admin<br/>Account section pinned bottom"]
        Mobile["Mobile/Tablet<br/>BottomNav: 2 destinations (Home + My properties)<br/>Drawer: account home + gradient map CTA"]
    end

    %% === Deep Links ===
    subgraph DeepLinks["Deep Links"]
        direction LR
        DL1["yemenreal://property/{id} â†’ /property/{id}"]
        DL2["yemenreal://login-callback â†’ /auth-callback"]
        DL3["https://alomory.net/property/*<br/>(HTTPS App Links â€” pending domain/hosting)"]
    end

    %% === Back Button Policy ===
    subgraph Back["Back Button (appBackPress)"]
        direction TB
        BP1["Overlay / sheet pop"]
        BP2["History back (GoRouter canPop/pop)"]
        BP3["Root: single back â†’ exit snackbar<br/>double back â†’ SystemNavigator.pop()"]
        BP4["Auth routes: pop back to Home (no exit hint)"]
    end

    %% === Connections ===
    Shell --> Auth
    Shell --> Main
    Shell --> Chrome
    Shell --> DeepLinks
    Shell --> Back

    Auth --> Home
    Main --> Auth

    Home -.->|context.push| Detail
    Home -.->|context.push| Map
    Home -.->|context.push| AddEdit
    Map -.->|context.push| Detail
    Map -.->|context.push| LocPicker
    Detail -.->|context.push| AddEdit
    AddEdit -.->|context.pop (Confirm)| Home
    AddEdit -.->|context.pop (Cancel)| Home
    Profile -.->|context.push| MyProps
    Profile -.->|context.push| Settings
    Settings -.->|demoModeSyncProvider| Auth
    Auth -.->|post-auth go| Home
    Auth -.->|deep link| Detail
    DL1 -.->|consume| Detail
    DL2 -.->|consume| Callback

    classDef shell fill:#e1f5fe,stroke:#01579b,stroke-width:2px
    classDef auth fill:#fff3e0,stroke:#e65100,stroke-width:2px
    classDef main fill:#e8f5e9,stroke:#1b5e20,stroke-width:2px
    classDef chrome fill:#f3e5f5,stroke:#4a148c,stroke-width:2px
    classDef deeplink fill:#ffebee,stroke:#b71c1c,stroke-width:2px
    classDef back fill:#eceff1,stroke:#37474f,stroke-width:2px

    class ShellEntry,Router shell
    class Login,Register,Forgot,Callback auth
    class Home,Map,Detail,AddEdit,LocPicker,Contract,Favorites,Profile,MyProps,Settings,SavedSearches,Notifications,RentalReq,Admin,SentryTest main
    class Desktop,Mobile chrome
    class DL1,DL2,DL3 deeplink
    class BP1,BP2,BP3,BP4 back
```



