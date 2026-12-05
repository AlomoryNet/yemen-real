# Database & Cache ERD

Two separated Mermaid `erDiagram` blocks: remote Supabase database and local cache (Hive CE + SharedPreferences).

## 1. Remote Database — Supabase Postgres

```mermaid
erDiagram
    PROPERTIES ||--o{ PROPERTY_ROOMS : "contains (room/bathroom, optional W×L)"
    PROPERTIES ||--o{ PROPERTY_IMAGES : "has"
    PROPERTIES }o--|| PROFILES : "owned_by"
    PROPERTIES }o--|{ COMMISSIONS : "commission per sale/rent"
    PROPERTIES }o--|{ SAVED_SEARCHES : "matched by notify_saved_search_matches()"
    PROPERTIES }o--|{ RENTAL_REQUESTS : "tenant requests about"
    PROPERTIES }o--|{ REPORTS : "reported by users"

    PROPERTY_ROOMS ||--|{ PROPERTY_IMAGES : "room images (optional)"

    PROFILES ||--o{ SAVED_SEARCHES : "creates (excludes own searches)"
    PROFILES ||--o{ RENTAL_REQUESTS : "tenant submits"
    PROFILES ||--o{ COMMISSIONS : "agent earns"
    PROFILES ||--o{ NOTIFICATIONS : "receives"
    PROFILES ||--o{ REPORTS : "files"

    SAVED_SEARCHES }o--|| PROPERTIES : "matches properties (gov/district contains)"
    RENTAL_REQUESTS }o--|| PROPERTIES : "references property_id"
    COMMISSIONS }o--|| PROPERTIES : "references property_id"
    NOTIFICATIONS }o--|| PROFILES : "user_id"

    PROPERTIES {
        string id PK
        string status "draft|published|hidden|archived|rejected"
        string title_ar
        string title_en
        text description_ar
        text description_en
        decimal price
        string currency "YER|SAR|USD"
        string property_type "apartment|villa|land|shop|office|other"
        string deal_type "sale|rent"
        int? number_of_levels "villa/house only"
        decimal? area_sqm "nullable, hidden in UI"
        string location_type "point|area"
        int radius_meters "0 or 100"
        decimal lat
        decimal lng
        string governorate "canonical Arabic key"
        string district
        int commission_percent "sale 0-10 / rent 0-50"
        datetime created_at
        datetime updated_at
    }

    PROPERTY_ROOMS {
        string id PK
        string property_id FK
        string type "room|bathroom"
        decimal? width_m
        decimal? length_m
    }

    PROPERTY_IMAGES {
        string id PK
        string property_id FK
        string url
        int sort_order
        bool is_primary
    }

    PROFILES {
        string id PK "auth.users id"
        string full_name
        string phone
        string? whatsapp
        string role "user|admin|super_admin"
        bool is_super_admin
        datetime created_at
    }

    SAVED_SEARCHES {
        string id PK
        string user_id FK
        string governorate
        string district
        string property_type
        int min_bedrooms
        decimal max_price
        bool is_active
        datetime created_at
    }

    RENTAL_REQUESTS {
        string id PK
        string user_id FK
        string property_id FK
        datetime? scheduled_visit_at
        string status "pending|approved|rejected"
        text message
        datetime created_at
    }

    COMMISSIONS {
        string id PK
        string property_id FK
        string agent_id FK
        decimal amount
        string currency
        string status "pending|paid"
        datetime created_at
    }

    NOTIFICATIONS {
        string id PK
        string user_id FK
        string title_ar
        string body_ar
        bool is_read
        datetime created_at
    }

    REPORTS {
        string id PK
        string reporter_id FK
        string target_type "property|user|request"
        string target_id
        string reason
        datetime created_at
    }
```

**RPC / triggers (annotated, not entities):**
- `increment_property_views(property_id)` — increments view count on property detail
- `notify_saved_search_matches()` — trigger on properties insert/update; excludes owner's own searches; bidirectional governorate/district contains matching; 0,0 = missing coordinates; falls back to governorate center

**Migrations:** `20261016_initial_schema.sql`, `20261018_sole_publishing_admin.sql`, `20261128_rental_request_visits.sql`, `20261128_saved_searches_and_alerts.sql`, `20261130_property_location_area.sql`, `20261204_property_rooms_type_levels_area_nullable.sql`

## 2. Local Cache — Hive CE + SharedPreferences

```mermaid
erDiagram
    Box["Hive Box: app_cache"] {
        string viewed_properties "JSON list, max 100 entries"
        string favorites_<userId> "JSON list per user"
        datetime _cached_at "per entry"
    }

    Box ||--o{ CachedProperty : "stores as JSON"
    Box ||--o{ CachedFavorites : "keyed by userId"

    CachedProperty {
        string id
        string title_ar
        decimal price
        string currency
        datetime _cached_at
    }

    CachedFavorites {
        string userId FK
        list<Property> properties
    }

    SharedPreferences["SharedPreferences (key→value)"] {
        string settings_governorate
        string settings_district
        bool? showDemoData "tri-state: true|null; false not persisted"
        string currency_code "YER|SAR|USD"
        decimal usd_to_yer_rate "default 250"
        decimal sar_to_yer_rate "default 66.7"
        string addPropertyStyle "outline|fab"
        bool notificationsEnabled
        string defaultMapView "list|map"
        string textSize "small|medium|large"
    }

    DemoStore["DemoPropertiesGenerator.cachedDemoProperties<br/>440 listings, generated once per process"] {
        list<Property> properties
        bool isDemoMode "from AppConfig / SettingsState"
    }

    LocalCacheService["LocalCacheService"] {
        void init() "Hive.initFlutter() + Hive.openBox('app_cache')"
        void cacheProperty(Property)
        List<Property> getViewedProperties()
        Property? getCachedProperty(String id)
        void cacheFavorites(String userId, List<Property>)
        List<Property> getCachedFavorites(String userId)
        void clearUserData() "on sign-out: delete favorites_* + viewed_properties"
    }

    LocalCacheService ||--|| Box : "uses"
    LocalCacheService ||--o{ SharedPreferences : "indirectly via SettingsState"

    SharedPreferences ||--o{ DemoStore : "controls demo vs live"

    SupabaseService["SupabaseService<br/>client: SupabaseClient"] {
        void initialize()
        PostgrestFilterBuilder from(String table)
    }
    SupabaseService ||--o{ Box : "falls back to client when Hive unavailable"
    StorageService["StorageService<br/>falls back to SupabaseService.client"] {
        dynamic read/write
    }
    StorageService ||--|| SupabaseService : "fallback"
```
