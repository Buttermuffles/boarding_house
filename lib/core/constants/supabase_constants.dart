class SupabaseConstants {
  SupabaseConstants._();

  // Tables
  static const profiles = 'profiles';
  static const rooms = 'rooms';
  static const tenants = 'tenants';
  static const payments = 'payments';
  static const utilityBills = 'utility_bills';
  static const utilityRateConfigs = 'utility_rate_configs';
  static const announcements = 'announcements';
  static const maintenanceRequests = 'maintenance_requests';
  static const announcementReads = 'announcement_reads';
  static const subscriptionPlans = 'subscription_plans';
  static const landlordSubscriptions = 'landlord_subscriptions';
  static const subscriptionInvoices = 'subscription_invoices';

  // Views
  static const tenantBillingSummary = 'tenant_billing_summary';
  static const landlordDashboardSummary = 'landlord_dashboard_summary';
  static const utilityBillHistory = 'utility_bill_history';

  // Storage buckets
  static const avatarsBucket = 'avatars';
  static const roomPhotosBucket = 'room-photos';
  static const requestPhotosBucket = 'request-photos';
  static const meterPhotosBucket = 'meter-photos';

  // Edge functions
  static const recordUtilityBill = 'record-utility-bill';
  static const generateSoa = 'generate-soa';
  static const checkSubscriptionLimits = 'check-subscription-limits';
}
