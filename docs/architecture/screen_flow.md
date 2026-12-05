# Screen Flow

Mermaid `flowchart TD` of GoRouter navigation for the Yemen Real Estate Portal.

```mermaid
flowchart TD
    subgraph Shell["ShellRoute + AppThemeScope"]
        direction TB
        ShellEntry["App Entry: main() -> ProviderScope"]
        Router["GoRouter<br/>observers: SentryNavigatorObserver"]
        ShellEntry --> Router
    end

    subgraph Auth["Auth (drawer/rail CTA only)"]
        direction LR
        Login["/login<br/>push then go post-auth"]
        Register["/register<br/>login-register uses pushReplacement"]
        Forgot["/forgot-password"]
        Callback["/auth-callback<br/>recovery -> in-app new-password form"]
        Login <--> Register
        Login --> Forgot
        Register --> Login
    end

    subgraph Main["Main Routes"]
        direction TB
        Home["/<br/>Home"]
        MapScreen["/map<br/>full-screen map + list toggle"]
        Detail["/property/{id}<br/>top-level route"]
        AddEdit["/add-edit-property<br/>location picker -> form -> save"]
        LocPicker["/location-picker<br/>deferred full-screen map"]
        Contract["/contract<br/>preview + editor sheet"]
        Favorites["/favorites"]
        Profile["/profile<br/>pushed hierarchical page"]
        MyProps["/my-properties<br/>paginated owner listings"]
        Settings["/settings<br/>city, currency, demo mode"]
        SavedSearches["/saved-searches"]
        Notifications["/notifications"]
        RentalReq["/rental-requests<br/>My Rental Requests"]
        Admin["/admin<br/>deferred, super-admin only"]
        SentryTest["/sentry-test-error<br/>throws test Exception"]
    end

    subgraph Chrome["Chrome by Breakpoint"]
        direction TB
        Desktop["Desktop >= 1100dp<br/>Expanded NavigationRail<br/>Home/Search/Map/Favorites + My properties/Requests/Profile + Admin"]
        Mobile["Mobile/Tablet<br/>BottomNav: Home + My properties<br/>Drawer: account home + map CTA"]
    end

    subgraph DeepLinks["Deep Links"]
        direction LR
        DL1["yemenreal://property/{id} -> /property/{id}"]
        DL2["yemenreal://login-callback -> /auth-callback"]
        DL3["https://alomory.net/property/*<br/>HTTPS App Links pending"]
    end

    subgraph BackNav["Back Button Policy (appBackPress)"]
        direction TB
        BP1["Overlay / sheet pop"]
        BP2["History back (GoRouter canPop/pop)"]
        BP3["Root: single back -> exit snackbar<br/>double back -> SystemNavigator.pop()"]
        BP4["Auth routes: pop back to Home"]
    end

    Shell --> Auth
    Shell --> Main
    Shell --> Chrome
    Shell --> DeepLinks
    Shell --> BackNav

    Auth --> Home
    Main --> Auth

    Home -.->|push| Detail
    Home -.->|push| MapScreen
    Home -.->|push| AddEdit
    MapScreen -.->|push| Detail
    MapScreen -.->|push| LocPicker
    Detail -.->|push| AddEdit
    AddEdit -.->|pop confirm| Home
    AddEdit -.->|pop cancel| Home
    Profile -.->|push| MyProps
    Profile -.->|push| Settings
    Settings -.->|demo mode sync| Auth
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
    class Home,MapScreen,Detail,AddEdit,LocPicker,Contract,Favorites,Profile,MyProps,Settings,SavedSearches,Notifications,RentalReq,Admin,SentryTest main
    class Desktop,Mobile chrome
    class DL1,DL2,DL3 deeplink
    class BP1,BP2,BP3,BP4 back
```
