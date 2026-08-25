# trips/models.py
from django.db import models
from django.conf import settings
from django.utils import timezone

# 1. Abstract Base Model for Timestamps
class TimeStampedModel(models.Model):    
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        abstract = True

class Location(TimeStampedModel):
    name = models.CharField(max_length=200)
    address = models.TextField(blank=True, null=True)

    def __str__(self):
        return self.name

class Trip(TimeStampedModel):
    class Status(models.TextChoices):
        PENDING = 'pending', 'Pending Approval'
        APPROVED = 'approved', 'Approved'
        REJECTED = 'rejected', 'Rejected'
        IN_PROGRESS = 'in_progress', 'In Progress'
        COMPLETED = 'completed', 'Completed'

    user = models.ForeignKey(settings.AUTH_USER_MODEL, on_delete=models.CASCADE, related_name='trips') # Driver
    start_location = models.CharField(max_length=255)
    remarks = models.TextField(blank=True, null=True)
    status = models.CharField(max_length=20, choices=Status.choices, default=Status.PENDING)
    
    # Financial & Approval fields
    trip_amount = models.DecimalField(max_digits=12, decimal_places=2, default=0.00) # Added by Admin/Approver
    approved_by = models.ForeignKey(
        settings.AUTH_USER_MODEL, 
        on_delete=models.SET_NULL, 
        null=True, 
        blank=True, 
        related_name='approved_trips'
    )
    approved_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)

    def __str__(self):
        return f"Trip #{self.id} (${self.trip_amount}) - {self.status}"

    @property
    def total_stops(self):
        return self.stops.count()

class TripStop(TimeStampedModel):
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='stops')
    destination = models.ForeignKey(Location, on_delete=models.CASCADE)
    stop_order = models.PositiveIntegerField(default=1)
    is_final = models.BooleanField(default=False)

    class Meta:
        ordering = ['stop_order']

    def __str__(self):
        return f"Trip #{self.trip_id} - Stop {self.stop_order}: {self.destination.name}"

class TripNotification(models.Model):
    class RoleTarget(models.TextChoices):
        ALL = 'all', 'All'
        ADMIN = 'admin', 'Admin'
        APPROVER = 'approver', 'Approver'
    trip = models.ForeignKey(Trip, on_delete=models.CASCADE, related_name='notifications')
    title = models.CharField(max_length=255)
    message = models.TextField()
    target_role = models.CharField(max_length=20, choices=RoleTarget.choices, default=RoleTarget.ALL)
    is_read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    def __str__(self):
        return f"{self.title} ({self.created_at.strftime('%H:%M:%S')})"