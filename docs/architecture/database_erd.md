# Database & Cache ERD

Two separated Mermaid `erDiagram` blocks: remote Supabase database and local cache (Hive CE + SharedPreferences).

## 1. Remote Database - Supabase Postgres

```mermaid
erDiagram
    PROPERTIES ||--o{ PROPERTY_ROOMS : "contains"
    PROPERTIES ||--o{ PROPERTY_IMAGES : "has"
    PROPERTIES }o--|| PROFILES : "owned_by"
    PROPERTIES ||--o{ COMMISSIONS : "commission"
    PROPERTIES ||--o{ RENTAL_REQUESTS : "requested_for"
    PROPERTIES ||--o{ REPORTS : "reported"

    PROFILES ||--o{ SAVED_SEARCHES : "creates"
    PROFILES ||--o{ RENTAL_REQUESTS : "submits"
    PROFILES ||--o{ COMMISSIONS : "earns"
    PROFILES ||--o{ NOTIFICATIONS : "receives"
    PROFILES ||--o{ REPORTS : "files"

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
        int number_of_levels "nullable, villa/house only"
        decimal area_sqm "nullable, hidden in UI"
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
        decimal width_m "nullable"
        decimal length_m "nullable"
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
        string whatsapp "nullable"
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
        datetime scheduled_visit_at "nullable"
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

**RPC / triggers (not entities):**
- `increment_property_views(property_id)` - increments view count on property detail.
- `notify_saved_search_matches()` - trigger on properties insert/update; excludes owner's own searches; bidirectional governorate/district contains matching; 0,0 treated as missing coordinates; falls back to governorate center.

**Migrations:** `20261016_initial_schema.sql`, `20261018_sole_publishing_admin.sql`, `20261128_rental_request_visits.sql`, `20261128_saved_searches_and_alerts.sql`, `20261130_property_location_area.sql`, `20261204_property_rooms_type_levels_area_nullable.sql`

## 2. Local Cache - Hive CE + SharedPreferences

```mermaid
erDiagram
    HIVE_APP_CACHE ||--o{ CACHED_VIEWED_PROPERTY : "viewed_properties JSON list (max 100)"
    HIVE_APP_CACHE ||--o{ CACHED_FAVORITES : "favorites_userId JSON list"

    HIVE_APP_CACHE {
        string box_name "app_cache"
        string viewed_properties_key "viewed_properties"
        string favorites_key_prefix "favorites_"
        int max_viewed "100"
    }

    CACHED_VIEWED_PROPERTY {
        string id
        string title_ar
        decimal price
        string currency
        datetime cached_at "_cached_at ISO8601"
    }

    CACHED_FAVORITES {
        string user_id FK
        string properties_json "JSON list of Property"
    }

    SHARED_PREFERENCES {
        string settings_governorate
        string settings_district
        string show_demo_data "tri-state true|null (false not persisted)"
        string currency_code "YER|SAR|USD"
        decimal usd_to_yer_rate "default 250"
        decimal sar_to_yer_rate "default 66.7"
        string add_property_style "outline|fab"
        bool notifications_enabled
        string default_map_view "list|map"
        string text_size "small|medium|large"
    }

    DEMO_STORE {
        string source "DemoPropertiesGenerator.cachedDemoProperties"
        int listing_count "440"
        string scope "generated once per process"
    }

    SHARED_PREFERENCES ||--o{ DEMO_STORE : "controls demo vs live"
```

**Notes (not ERD entities):**
- `LocalCacheService` (Hive CE): `init()` opens box `app_cache`; caches viewed properties and favorites as JSON; `clearUserData()` deletes `favorites_*` keys and `viewed_properties` on sign-out. Read-only cache (no offline mutation queue).
- `SupabaseService`: initializes Supabase client; falls back to demo when credentials absent.
- `StorageService`: falls back to `SupabaseService.client`.


