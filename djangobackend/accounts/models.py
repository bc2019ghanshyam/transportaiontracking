# accounts/models.py
from django.contrib.auth.models import AbstractUser
from django.db import models

class User(AbstractUser):
    class Role(models.TextChoices):
        ADMIN = 'admin', 'Admin'
        APPROVER = 'approver', 'Approver'
        PROCUREMENT = 'procurement', 'Procurement'
        DRIVER = 'driver', 'Driver'

    role = models.CharField(
        max_length=20,
        choices=Role.choices,
        default=Role.DRIVER
    )
    phone_number = models.CharField(max_length=15, blank=True, null=True)

    def __str__(self):
        return f"{self.username} ({self.get_role_display()})"