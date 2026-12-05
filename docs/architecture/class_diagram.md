# Class Diagram

Mermaid `classDiagram` of domain models, repositories, Riverpod providers, and services. Flutter `Widget` classes are excluded.

```mermaid
classDiagram
    %% === Domain Models ===
    class Property {
        <<domain model>>
        String id
        String status
        String titleAr
        String titleEn
        String descriptionAr
        String descriptionEn
        num price
        String currency
        String propertyType
        String dealType
        int? numberOfLevels
        num? areaSqm
        String locationType
        int radiusMeters
        double lat
        double lng
        String governorate
        String district
        int commissionPercent
        DateTime createdAt
        DateTime updatedAt
        bool get isArchived
        num get displayAreaSqm
        bool get isAreaLocation
        Map<String, dynamic> toJson()
        factory Property.fromJson(Map)
    }

    class PropertyRoom {
        <<domain model>>
        String id
        String propertyId
        String type "room|bathroom"
        double? widthM
        double? lengthM
    }

    class PropertyImage {
        <<domain model>>
        String id
        String propertyId
        String url
        int sortOrder
        bool isPrimary
    }

    class PropertyContract {
        <<domain model>>
        String id
        String propertyId
        String title
        String ownerAddress
        String paymentText
        String durationText
        String legalClauses
        static PropertyContract defaultTemplate(AppLocale)
    }

    class PropertyFilterSelection {
        <<domain model>>
        String governorate
        String district
        String propertyType
        int minBedrooms
        num maxPrice
        String? searchText
        bool featuredOnly
    }

    class MapQuery {
        <<domain model>>
        String searchText
        String governorateChip
        List<String> appliedFilters
        MapViewSource source
    }

    class LocationSelection {
        <<domain model>>
        LatLng coordinate
        String mode "point|area"
        int? radiusMeters
        String governorateLabel
        String districtLabel
    }

    class LocationItem {
        <<domain model>>
        String nameAr
        String nameEn
        String type "governorate|district"
        String parentId
        double? lat
        double? lng
    }

    class UserProfile {
        <<domain model>>
        String id
        String fullName
        String phone
        String? whatsapp
        String role
        bool isSuperAdmin
    }

    class SavedSearch {
        <<domain model>>
        String id
        String userId
        String governorate
        String district
        String propertyType
        int minBedrooms
        num maxPrice
        bool isActive
    }

    class RentalRequest {
        <<domain model>>
        String id
        String userId
        String propertyId
        DateTime? scheduledVisitAt
        String status
        String message
    }

    class Commission {
        <<domain model>>
        String id
        String propertyId
        String agentId
        num amount
        String currency
        String status
    }

    class NotificationItem {
        <<domain model>>
        String id
        String userId
        String titleAr
        String bodyAr
        bool isRead
    }

    class ReportItem {
        <<domain model>>
        String id
        String reporterId
        String targetType
        String targetId
        String reason
    }

    class CurrencyRates {
        <<domain model>>
        String base "YER"
        num usdToYer
        num sarToYer
        String approxLabel(num amount, String currency)
    }

    class UserPropertyStats {
        <<domain model>>
        int total
        int published
        int pending
        int archived
        num totalCommission
    }

    class AdminListPage<T> {
        <<generic>>
        List<T> items
        int totalCount
        int page
        int pageSize
        bool hasMore
    }

    class ContractDefaultText {
        <<utility>>
        static String title(AppLocale)
        static String ownerAddress(AppLocale)
        static String paymentText(AppLocale, num, String)
        static String durationText(AppLocale, int)
        static List<String> legalClauses(AppLocale)
    }

    %% === Repositories ===
    class PropertyRepository {
        <<repository>>
        SupabaseClient client
        Future<List<Property>> getProperties({filters})
        Future<int> getPropertyCount({filters})
        Future<Property?> getPropertyById(String id)
        Future<void> insert(Property)
        Future<void> update(Property)
        Future<void> updatePropertyStatus(String id, String status)
        List<Property> filterMapProperties(List<Property>, MapQuery)
    }

    class AuthRepository {
        <<repository>>
        SupabaseClient client
        Future<AuthResponse> signIn(String email, String password)
        Future<AuthResponse> signUp(String email, String password)
        Future<void> sendPasswordReset(String email)
        Future<void> updateUser(UserAttributes)
    }

    class AdminRepository {
        <<repository>>
        SupabaseClient client
        Future<AdminListPage<Property>> getPropertiesPage(int page, int pageSize)
        Future<AdminListPage<UserProfile>> getUsersPage(int page, int pageSize)
        Future<AdminListPage<Commission>> getCommissionsPage(int page, int pageSize)
        Future<AdminListPage<RentalRequest>> getRequestsPage(int page, int pageSize)
        Future<AdminListPage<ReportItem>> getReportsPage(int page, int pageSize)
        Future<int> getDashboardStats()
    }

    class AdminPaging {
        <<utility>>
        static Future<AdminListPage<T>> fetchPage<T>(...)
    }

    class NotificationRepository {
        <<repository>>
        Future<List<NotificationItem>> getUserNotifications(String userId)
        Future<void> markAsRead(String id)
    }

    class CommissionRepository {
        <<repository>>
        Future<List<Commission>> getAllForExport()
        Future<void> create(Commission)
    }

    class RentalRequestRepository {
        <<repository>>
        Future<List<RentalRequest>> getUserRequests(String userId)
        Future<void> scheduleVisit(String id, DateTime? visitAt)
    }

    class ReportRepository {
        <<repository>>
        Future<void> submit(ReportItem)
    }

    class SavedSearchRepository {
        <<repository>>
        Future<List<SavedSearch>> getUserSavedSearches(String userId)
        Future<void> create(SavedSearch)
        Future<void> delete(String id)
    }

    class LocationRepository {
        <<repository>>
        List<LocationItem> getGovernorates()
        List<LocationItem> getDistrictsForGovernorate(String gov)
    }

    %% === Providers / Notifiers ===
    class AuthProvider {
        <<riverpod notifier>>
        AuthState state
        Future<void> signIn(...)
        Future<void> signUp(...)
        Future<void> signOut()
        void handleRecovery(String token)
    }

    class DemoModeProvider {
        <<riverpod notifier>>
        bool? isDemoMode
        void setForceDemoModeForTesting(bool?)
    }

    class DemoModeSyncProvider {
        <<riverpod provider>>
        void syncDemoMode(bool enabled)
        "signs out → seed/clear demo stores → invalidate cached providers"
    }

    class PropertyProvider {
        <<riverpod notifier>>
        Future<void> cacheProperty(Property)
        Property? getCachedProperty(String id)
        void refreshAllMapProperties()
    }

    class MapQueryProvider {
        <<riverpod provider>>
        MapQuery value
        void seed(MapScreenArgs)
        void applyFilter(FilterChange)
    }

    class DashboardFilterProvider {
        <<riverpod notifier>>
        String governorate
        String district
        void setCity(String, String)
    }

    class FavoritesProvider {
        <<riverpod notifier>>
        Future<void> toggleFavorite(String propertyId)
        Future<List<Property>> getFavorites()
        void cacheFavorites(String userId, List<Property>)
    }

    class SettingsProvider {
        <<riverpod notifier>>
        String governorate
        String district
        String currencyCode
        num usdToYerRate
        num sarToYerRate
        void setCity(String, String)
        void resetAllSettings()
    }

    class AdminProvider {
        <<riverpod notifier>>
        AdminListPage<Property> propertiesPage
        AdminListPage<UserProfile> usersPage
        void loadMore(String tab)
    }

    class AdminPagingProvider {
        <<riverpod provider>>
        AdminListPage<T> page(String tab, int page)
    }

    class HomeNearbyPropertiesProvider {
        <<riverpod provider>>
        List<Property> nearby(String governorate, double radiusKm)
    }

    class MapOfflineProvider {
        <<riverpod provider>>
        Future<void> downloadOfflinePack()
        Future<void> deleteOfflinePack()
        bool isOfflineAvailable()
    }

    class LocationProvider {
        <<riverpod notifier>>
        LatLng? currentLocation
        bool permissionGranted
        Future<void> requestLocation()
    }

    class NotificationProvider {
        <<riverpod notifier>>
        List<NotificationItem> notifications
        Future<void> markAllRead()
    }

    class RentalRequestProvider {
        <<riverpod notifier>> autoDispose
        List<RentalRequest> userRequests
        void submit(RentalRequest)
        void invalidateAfterSubmit()
    }

    class SavedSearchProvider {
        <<riverpod notifier>>
        List<SavedSearch> searches
    }

    %% === Services ===
    class SupabaseService {
        <<service>>
        static SupabaseService instance
        SupabaseClient client
        Future<void> initialize()
        Future<void> ensureDemoData()
        Future<void> clearDemoSession()
    }

    class LocalCacheService {
        <<service>> Hive CE
        static Box<dynamic>? box
        static Future<void> init()
        static Future<void> cacheProperty(Property)
        static List<Property> getViewedProperties()
        static Property? getCachedProperty(String id)
        static Future<void> cacheFavorites(String userId, List<Property>)
        static List<Property> getCachedFavorites(String userId)
        static Future<void> clearUserData()
    }

    class StorageService {
        <<service>>
        static dynamic read(String key)
        static Future<void> write(String key, dynamic value)
        "falls back to SupabaseService.client"
    }

    class ContractService {
        <<service>>
        Future<String> generatePdf(PropertyContract, bool isAr)
        Future<void> saveContract(PropertyContract)
    }

    class DeviceLocationService {
        <<service>>
        static Future<Position?> currentLocationIfPermitted()
        static Future<Position?> requestLocation()
        static Future<Position?> getLastKnownPosition()
    }

    class MapOfflineService {
        <<service>>
        static Future<void> configureAmbientCache()
        static Future<void> downloadYemenPack() "z5-10, ~1105 tiles / ~9 MB"
    }

    class ExternalCommunicationService {
        <<service>>
        Future<void> launchPhone(String number)
        Future<void> launchWhatsApp(String number, String message)
        Future<void> launchDirections(LatLng dest)
    }

    class AppThemeScope {
        <<widget>>
        static void wrap(BuildContext, Widget)
        "keys route subtree by effective brightness"
    }

    class GlobalAppBackHandler {
        <<widget>>
        static bool appBackPress(BuildContext)
    }

    class SentryNavigatorObserver {
        <<widget extends NavigatorObserver>>
        void didPush(Route, Route?)
        void didPop(Route, Route?)
        "captures navigation errors to Sentry"
    }

    %% === Dependencies ===
    PropertyRepository --> SupabaseClient
    PropertyRepository --> LocalCacheService
    AuthRepository --> SupabaseClient
    AdminRepository --> SupabaseClient
    NotificationRepository --> SupabaseClient
    CommissionRepository --> SupabaseClient
    RentalRequestRepository --> SupabaseClient
    ReportRepository --> SupabaseClient
    SavedSearchRepository --> SupabaseClient
    LocationRepository --> SupabaseClient

    PropertyRepository --> Property
    PropertyRepository --> PropertyFilterSelection
    PropertyRepository --> MapQuery

    AuthProvider --> AuthRepository
    DemoModeSyncProvider --> AuthProvider
    DemoModeSyncProvider --> PropertyProvider
    DemoModeSyncProvider --> DemoModeProvider
    PropertyProvider --> PropertyRepository
    PropertyProvider --> LocalCacheService
    MapQueryProvider --> MapQuery
    FavoritesProvider --> LocalCacheService
    FavoritesProvider --> PropertyRepository
    SettingsProvider --> SharedPreferences
    AdminProvider --> AdminRepository
    RentalRequestProvider --> RentalRequestRepository
    RentalRequestProvider --> LocalCacheService

    LocalCacheService --> Box "Hive Box<dynamic>"
    LocalCacheService --> Property
    SupabaseService --> SupabaseClient
    StorageService --> SupabaseService

    AuthProvider --> SentryNavigatorObserver "navigation error tracking"
    AppThemeScope --> GlobalAppBackHandler
```
