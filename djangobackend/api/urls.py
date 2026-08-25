# trips/urls.py
from django.urls import path
from .views import (
    TripListCreateView, 
    TripDetailDeleteView, 
    ApproverTripListView, 
    ApproveTripActionView
)

urlpatterns = [
    # Driver Endpoints
    path('api/trips/', TripListCreateView.as_view(), name='trip_list_create'),
    path('api/trips/<int:pk>/', TripDetailDeleteView.as_view(), name='trip_detail_delete'), # Supports DELETE
    
    # Approver Endpoints
    path('api/approver/trips/', ApproverTripListView.as_view(), name='approver_trips'),
    path('api/approver/trips/<int:pk>/approve/', ApproveTripActionView.as_view(), name='approve_trip'),
]