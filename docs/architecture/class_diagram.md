# Class Diagram

Mermaid `classDiagram` of domain models, repositories, Riverpod providers, and services. Flutter `Widget` classes are excluded.

```mermaid
classDiagram
    class Property {
        +String id
        +String status
        +String titleAr
        +String titleEn
        +String descriptionAr
        +String descriptionEn
        +num price
        +String currency
        +String propertyType
        +String dealType
        +int numberOfLevels
        +num areaSqm
        +String locationType
        +int radiusMeters
        +double lat
        +double lng
        +String governorate
        +String district
        +int commissionPercent
        +DateTime createdAt
        +DateTime updatedAt
        +bool isArchived
        +num displayAreaSqm
        +bool isAreaLocation
        +toJson() Map
        +fromJson(Map)$ Property
    }

    class PropertyRoom {
        +String id
        +String propertyId
        +String type
        +double widthM
        +double lengthM
    }

    class PropertyImage {
        +String id
        +String propertyId
        +String url
        +int sortOrder
        +bool isPrimary
    }

    class PropertyContract {
        +String id
        +String propertyId
        +String title
        +String ownerAddress
        +String paymentText
        +String durationText
        +String legalClauses
        +defaultTemplate(AppLocale)$ PropertyContract
    }

    class PropertyFilterSelection {
        +String governorate
        +String district
        +String propertyType
        +int minBedrooms
        +num maxPrice
        +String searchText
        +bool featuredOnly
    }

    class MapQuery {
        +String searchText
        +String governorateChip
        +List~String~ appliedFilters
        +String source
    }

    class LocationSelection {
        +LatLng coordinate
        +String mode
        +int radiusMeters
        +String governorateLabel
        +String districtLabel
    }

    class LocationItem {
        +String nameAr
        +String nameEn
        +String type
        +String parentId
        +double lat
        +double lng
    }

    class UserProfile {
        +String id
        +String fullName
        +String phone
        +String whatsapp
        +String role
        +bool isSuperAdmin
    }

    class SavedSearch {
        +String id
        +String userId
        +String governorate
        +String district
        +String propertyType
        +int minBedrooms
        +num maxPrice
        +bool isActive
    }

    class RentalRequest {
        +String id
        +String userId
        +String propertyId
        +DateTime scheduledVisitAt
        +String status
        +String message
    }

    class Commission {
        +String id
        +String propertyId
        +String agentId
        +num amount
        +String currency
        +String status
    }

    class NotificationItem {
        +String id
        +String userId
        +String titleAr
        +String bodyAr
        +bool isRead
    }

    class ReportItem {
        +String id
        +String reporterId
        +String targetType
        +String targetId
        +String reason
    }

    class CurrencyRates {
        +String base
        +num usdToYer
        +num sarToYer
        +approxLabel(num amount, String currency) String
    }

    class UserPropertyStats {
        +int total
        +int published
        +int pending
        +int archived
        +num totalCommission
    }

    class AdminListPage~T~ {
        +List~T~ items
        +int totalCount
        +int page
        +int pageSize
        +bool hasMore
    }

    class ContractDefaultText {
        +title(AppLocale)$ String
        +ownerAddress(AppLocale)$ String
        +paymentText(AppLocale, num, String)$ String
        +durationText(AppLocale, int)$ String
        +legalClauses(AppLocale)$ List~String~
    }

    class PropertyRepository {
        +SupabaseClient client
        +getProperties() Future
        +getPropertyCount() Future
        +getPropertyById(String id) Future
        +insert(Property property) Future
        +update(Property property) Future
        +updatePropertyStatus(String id, String status) Future
        +filterMapProperties(List properties, MapQuery query) List
    }

    class AuthRepository {
        +SupabaseClient client
        +signIn(String email, String password) Future
        +signUp(String email, String password) Future
        +sendPasswordReset(String email) Future
        +updateUser(UserAttributes attrs) Future
    }

    class AdminRepository {
        +SupabaseClient client
        +getPropertiesPage(int page, int pageSize) Future
        +getUsersPage(int page, int pageSize) Future
        +getCommissionsPage(int page, int pageSize) Future
        +getRequestsPage(int page, int pageSize) Future
        +getReportsPage(int page, int pageSize) Future
        +getDashboardStats() Future
    }

    class NotificationRepository {
        +getUserNotifications(String userId) Future
        +markAsRead(String id) Future
    }

    class CommissionRepository {
        +getAllForExport() Future
        +create(Commission commission) Future
    }

    class RentalRequestRepository {
        +getUserRequests(String userId) Future
        +scheduleVisit(String id, DateTime visitAt) Future
    }

    class ReportRepository {
        +submit(ReportItem report) Future
    }

    class SavedSearchRepository {
        +getUserSavedSearches(String userId) Future
        +create(SavedSearch search) Future
        +delete(String id) Future
    }

    class LocationRepository {
        +getGovernorates() List
        +getDistrictsForGovernorate(String gov) List
    }

    class AuthProvider {
        +AuthState state
        +signIn() Future
        +signUp() Future
        +signOut() Future
        +handleRecovery(String token) void
    }

    class DemoModeProvider {
        +bool isDemoMode
        +setForceDemoModeForTesting(bool value) void
    }

    class DemoModeSyncProvider {
        +syncDemoMode(bool enabled) void
    }

    class PropertyProvider {
        +cacheProperty(Property property) Future
        +getCachedProperty(String id) Property
        +refreshAllMapProperties() void
    }

    class MapQueryProvider {
        +MapQuery value
        +seed(MapScreenArgs args) void
        +applyFilter(Object filterChange) void
    }

    class DashboardFilterProvider {
        +String governorate
        +String district
        +setCity(String gov, String dist) void
    }

    class FavoritesProvider {
        +toggleFavorite(String propertyId) Future
        +getFavorites() Future
        +cacheFavorites(String userId, List properties) void
    }

    class SettingsProvider {
        +String governorate
        +String district
        +String currencyCode
        +num usdToYerRate
        +num sarToYerRate
        +setCity(String gov, String dist) void
        +resetAllSettings() void
    }

    class AdminProvider {
        +AdminListPage propertiesPage
        +AdminListPage usersPage
        +loadMore(String tab) void
    }

    class HomeNearbyPropertiesProvider {
        +nearby(String governorate, double radiusKm) List
    }

    class MapOfflineProvider {
        +downloadOfflinePack() Future
        +deleteOfflinePack() Future
        +isOfflineAvailable() bool
    }

    class LocationProvider {
        +LatLng currentLocation
        +bool permissionGranted
        +requestLocation() Future
    }

    class NotificationProvider {
        +List notifications
        +markAllRead() Future
    }

    class RentalRequestProvider {
        +List userRequests
        +submit(RentalRequest request) void
        +invalidateAfterSubmit() void
    }

    class SavedSearchProvider {
        +List searches
    }

    class SupabaseService {
        +client SupabaseClient
        +initialize()$ Future
        +ensureDemoData() Future
        +clearDemoSession() Future
    }

    class LocalCacheService {
        +box Box
        +init()$ Future
        +cacheProperty(Property property)$ Future
        +getViewedProperties()$ List
        +getCachedProperty(String id)$ Property
        +cacheFavorites(String userId, List properties)$ Future
        +getCachedFavorites(String userId)$ List
        +clearUserData()$ Future
    }

    class StorageService {
        +read(String key)$ dynamic
        +write(String key, dynamic value)$ Future
    }

    class ContractService {
        +generatePdf(PropertyContract contract, bool isAr) Future
        +saveContract(PropertyContract contract) Future
    }

    class DeviceLocationService {
        +currentLocationIfPermitted()$ Future
        +requestLocation()$ Future
        +getLastKnownPosition()$ Future
    }

    class MapOfflineService {
        +configureAmbientCache()$ Future
        +downloadYemenPack()$ Future
    }

    class ExternalCommunicationService {
        +launchPhone(String number) Future
        +launchWhatsApp(String number, String message) Future
        +launchDirections(LatLng dest) Future
    }

    class AppThemeScope {
        +wrap(BuildContext context, Widget child)$ void
    }

    class GlobalAppBackHandler {
        +appBackPress(BuildContext context)$ bool
    }

    class SentryNavigatorObserver {
        +didPush(Route route, Route previousRoute) void
        +didPop(Route route, Route previousRoute) void
    }

    PropertyRepository --> SupabaseService
    PropertyRepository --> LocalCacheService
    PropertyRepository --> Property
    PropertyRepository --> PropertyFilterSelection
    PropertyRepository --> MapQuery
    AuthRepository --> SupabaseService
    AdminRepository --> SupabaseService
    NotificationRepository --> SupabaseService
    CommissionRepository --> SupabaseService
    RentalRequestRepository --> SupabaseService
    ReportRepository --> SupabaseService
    SavedSearchRepository --> SupabaseService
    LocationRepository --> SupabaseService

    AuthProvider --> AuthRepository
    DemoModeSyncProvider --> AuthProvider
    DemoModeSyncProvider --> PropertyProvider
    DemoModeSyncProvider --> DemoModeProvider
    PropertyProvider --> PropertyRepository
    PropertyProvider --> LocalCacheService
    FavoritesProvider --> LocalCacheService
    FavoritesProvider --> PropertyRepository
    SettingsProvider --> SharedPreferences
    AdminProvider --> AdminRepository
    RentalRequestProvider --> RentalRequestRepository
    RentalRequestProvider --> LocalCacheService
    SavedSearchProvider --> SavedSearchRepository

    LocalCacheService --> Property
    SupabaseService --> SupabaseClient
    StorageService --> SupabaseService
    AuthProvider --> SentryNavigatorObserver
    AppThemeScope --> GlobalAppBackHandler
```


