# Sequence Flows

Mermaid `sequenceDiagram` blocks for key flows in the Yemen Real Estate Portal.

## 1. Auth Flow

```mermaid
sequenceDiagram
    participant UI as UI Screen
    participant AC as AuthController (AuthProvider)
    participant SA as SupabaseAuth
    participant GR as GoRouter
    participant LS as LocalCacheService (Hive)
    participant DS as DemoModeSyncProvider

    UI->>AC: signIn(email, password) / signUp(...)
    AC->>SA: signInWithPassword / signUp
    SA-->>AC: AuthResponse (user, session)
    AC->>GR: context.go('/') post-auth
    GR-->>UI: Home screen

    UI->>AC: forgotPassword(email)
    AC->>SA: resetPasswordForEmail(email, redirectTo: yemenreal://login-callback)
    SA-->>UI: email sent (reset link in Gmail)
    UI->>GR: deep link yemenreal://login-callback?type=recovery
    GR->>UI: /auth-callback (in-app new-password form)
    UI->>AC: updateUser(newPassword)
    AC->>SA: auth.updateUser(UserAttributes)
    SA-->>AC: password updated
    AC->>GR: context.go('/login')
    GR-->>UI: Login screen

    UI->>DS: toggle demo mode on/off
    DS->>AC: signOut() before flipping
    AC->>SA: signOut()
    AC->>LS: clearUserData() (delete favorites_* + viewed_properties)
    DS->>DS: seed demo stores (ensureDemoData) OR clear
    DS->>GR: invalidate cached providers (not eager admin paginators)
    GR-->>UI: Home (demo or real-empty)
```

## 2. Offline-First Data Read / Sync

```mermaid
sequenceDiagram
    participant UI as UI Screen
    participant CP as Controller (Provider)
    participant REPO as PropertyRepository
    participant HIVE as Hive Box (app_cache)
    participant SB as SupabaseClient

    UI->>CP: getCachedProperty(id) / getViewedProperties()
    CP->>HIVE: box.get('viewed_properties') or JSON decode
    alt Cache Hit
        HIVE-->>CP: Property JSON (+ _cached_at)
        CP-->>UI: render cached property
    else Cache Miss
        CP->>SB: from('properties').select().eq('id', id).single()
        SB-->>CP: property row
        CP->>HIVE: box.put('viewed_properties', JSON with _cached_at)
        HIVE-->>CP: ok
        CP-->>UI: render property
    end

    UI->>CP: getCachedFavorites(userId)
    CP->>HIVE: box.get('favorites_userId')
    alt Hit
        HIVE-->>CP: favorites JSON
    else Miss
        CP->>SB: from('saved_searches')... / favorites table
        SB-->>CP: favorite properties
        CP->>HIVE: box.put('favorites_userId', JSON)
        HIVE-->>CP: ok
    end
    CP-->>UI: render favorites
```

## 3. Core Write / Mutation Flow

```mermaid
sequenceDiagram
    participant UI as Add/Edit Screen
    participant CP as PropertyProvider
    participant REPO as PropertyRepository
    participant SB as SupabaseClient
    participant HIVE as Hive Box
    participant AMP as allMapPropertiesProvider

    UI->>CP: saveProperty(property)
    CP->>REPO: insert() or update()
    REPO->>SB: from('properties').upsert(...)
    SB-->>REPO: saved row
    REPO->>AMP: invalidate / refresh
    AMP-->>REPO: updated list
    CP->>HIVE: cacheProperty(property)
    HIVE-->>CP: ok
    CP-->>UI: saved + navigate back (context.pop)
    UI->>UI: show snackbar / navigate to detail
```

## 4. Sentry Error & Navigation Flow

```mermaid
sequenceDiagram
    participant UI as Any Screen
    participant RO as SentryNavigatorObserver
    participant SF as SentryFlutter
    participant SDK as Sentry SDK
    participant DSN as String.fromEnvironment('SENTRY_DSN')

    note over DSN: empty â†’ runApp without Sentry<br/>non-empty â†’ SentryFlutter.init
    DSN->>SF: options.dsn = sentryDsn<br/>sendDefaultPii = false<br/>tracesSampleRate = 0.2
    SF->>SDK: init

    UI->>RO: route push / pop (NavigatorObserver)
    RO->>SF: captureNavigationEvent()
    SF->>SDK: breadcrumb / transaction

    UI->>UI: navigate to /sentry-test-error
    UI->>UI: throw Exception('Sentry test error ...')
    UI->>SF: captureException()
    SF->>SDK: send event (PII scrubbed via beforeSend)
```




