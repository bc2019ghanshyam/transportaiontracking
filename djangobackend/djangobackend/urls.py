# djangobackend/urls.py
from django.contrib import admin
from django.urls import path
from rest_framework_simplejwt.views import TokenRefreshView
from accounts.views import CustomTokenObtainPairView
from api.views import (
    TripListCreateView, 
    TripDetailDeleteView, 
    ApproverTripListView, 
    ApproveTripActionView,
    AdminTripListView, 
    AdminAssignAmountOrApproveView,
    ProcurementTripsListView,
    ExportCompletedTripsPDFView,
    NotificationListView, 
    MarkNotificationReadView
)

urlpatterns = [
    path('admin/', admin.site.urls),

    # Auth
    path('api/auth/login/', CustomTokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('api/auth/token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),

    # Driver Trips
    path('api/trips/', TripListCreateView.as_view(), name='trip_list_create'),
    path('api/trips/<int:pk>/', TripDetailDeleteView.as_view(), name='trip_detail_delete'),

    # Approver Actions (With Amount Assignment)
    path('api/approver/trips/', ApproverTripListView.as_view(), name='approver_trips'),
    path('api/approver/trips/<int:pk>/approve/', ApproveTripActionView.as_view(), name='approve_trip'),

    # Admin Exclusive Trip Approval Endpoints
    path('api/admin/trips/', AdminTripListView.as_view(), name='admin_trips'),
    path('api/admin/trips/<int:pk>/approve/', AdminAssignAmountOrApproveView.as_view(), name='admin_approve_or_assign'),

    # Procurement Dashboard & PDF Export
    # path('api/procurement/trips/', ProcurementTripsListView.as_view(), name='procurement_trips'),
    # path('api/procurement/export-pdf/', ExportCompletedTripsPDFView.as_view(), name='procurement_export_pdf'),

    path('api/procurement/trips/', ProcurementTripsListView.as_view(), name='procurement_trips'),
    path('api/procurement/export-pdf/', ExportCompletedTripsPDFView.as_view(), name='procurement_export_pdf'),

    path('api/notifications/', NotificationListView.as_view(), name='notifications_list'),
    path('api/notifications/read/', MarkNotificationReadView.as_view(), name='notifications_read_all'),
    path('api/notifications/<int:pk>/read/', MarkNotificationReadView.as_view(), name='notifications_read_single'),
]