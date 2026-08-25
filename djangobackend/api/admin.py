# trips/admin.py
from django.contrib import admin
from .models import Location, Trip, TripStop, TripNotification

class TripStopInline(admin.TabularInline):
    model = TripStop
    extra = 1

@admin.register(Trip)
class TripAdmin(admin.ModelAdmin):
    list_display = ['id', 'user', 'start_location', 'status', 'trip_amount', 'approved_by', 'created_at']
    list_filter = ['status', 'created_at']
    search_fields = ['start_location', 'user__username', 'remarks']
    inlines = [TripStopInline]

@admin.register(TripNotification)
class TripNotificationAdmin(admin.ModelAdmin):
    list_display = ['id', 'title', 'trip', 'is_read', 'created_at']
    list_filter = ['is_read', 'created_at']

admin.site.register(Location)
admin.site.register(TripStop)