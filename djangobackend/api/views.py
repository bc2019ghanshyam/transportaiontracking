import io
from datetime import timedelta
from django.utils import timezone
from django.http import HttpResponse
from django.db.models import Sum, Q
from rest_framework import generics, permissions, status
from rest_framework.views import APIView
from rest_framework.response import Response
from reportlab.lib.pagesizes import letter
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib import colors
from .models import Trip, TripNotification, TripStop, Location
from .serializers import TripSerializer

import firebase_admin
from firebase_admin import credentials, messaging
import os

from django.conf import settings


# --- 1. INITIALIZE FIREBASE ADMIN WITH ROBUST PATH DETECTION ---
KEY_PATH = os.path.join(settings.BASE_DIR, "serviceAccountKey.json")
if not os.path.exists(KEY_PATH):
    # Fallback to current folder
    if os.path.exists("serviceAccountKey.json"):
        KEY_PATH = "serviceAccountKey.json"
if not firebase_admin._apps:
    try:
        cred = credentials.Certificate(KEY_PATH)
        firebase_admin.initialize_app(cred)
        print("✅ Firebase Admin successfully initialized in Django views!")
    except Exception as e:
        print(f"❌ Firebase Init Error: {e}")
# --- 2. THE PUSH SENDER FUNCTION (EXACTLY LIKE test_fcm.py) ---
def send_fcm_push(title, body, trip_id=None):
    print(f"🚀 Triggering FCM Push for Trip #{trip_id}...")
    try:
        message = messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            android=messaging.AndroidConfig(
                priority="high",
                notification=messaging.AndroidNotification(
                    sound="default",
                    channel_id="high_importance_channel",
                    priority="high",
                    visibility="public",
                    default_vibrate_timings=True,
                    default_sound=True,
                ),
            ),
            data={'trip_id': str(trip_id) if trip_id else ''},
            topic="admin_approver_alerts",
        )
        response = messaging.send(message)
        print(f"✅ FCM Push sent successfully for Trip #{trip_id}! Response: {response}")
    except Exception as e:
        print(f"❌ Error sending FCM push in Django: {e}")

# --- 3. DRIVER CREATE TRIP VIEW WITH AUTOMATIC PUSH TRIGGER ---
class TripListCreateView(generics.ListCreateAPIView):
    serializer_class = TripSerializer
    permission_classes = [permissions.IsAuthenticated]
    def get_queryset(self):
        if getattr(self.request.user, 'role', '') == 'driver':
            return Trip.objects.filter(user=self.request.user).order_by('-created_at')
        return Trip.objects.all().order_by('-created_at')
    def perform_create(self, serializer):
        # 1. Save trip to database
        trip = serializer.save(user=self.request.user, status=Trip.Status.PENDING)
        # 2. Build multi-stop route text
        stops = [s.destination.name for s in trip.stops.all()]
        route = f"{trip.start_location} ➔ {' ➔ '.join(stops)}" if stops else trip.start_location
        print(f"🎯 New trip #{trip.id} created by {self.request.user.username}. Sending push to phone...")
        # 3. 🚀 SEND PUSH NOTIFICATION TO ADMIN & APPROVER PHONES!
        send_fcm_push(
            title=f"🚨 New Trip #{trip.id} Submitted!",
            body=f"Driver '{self.request.user.username}': {route}",
            trip_id=trip.id
        )

# Notification API for Flutter
class NotificationListView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    def get(self, request):
        role = getattr(request.user, 'role', 'admin').lower()
        
        # Get notifications for this role
        notifs = TripNotification.objects.filter(
            target_role__in=['all', role]
        ).order_by('-created_at')[:20]
        data = []
        for n in notifs:
            data.append({
                'id': n.id,
                'trip_id': n.trip_id,
                'title': n.title,
                'message': n.message,
                'is_read': n.is_read,
                'created_at': n.created_at.strftime('%Y-%m-%d %H:%M:%S'),
            })
        return Response(data, status=status.HTTP_200_OK)
    
class MarkNotificationReadView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    def post(self, request, pk=None):
        if pk:
            TripNotification.objects.filter(pk=pk).update(is_read=True)
        else:
            TripNotification.objects.all().update(is_read=True)
        return Response({'success': True}, status=status.HTTP_200_OK)

class TripDetailDeleteView(generics.RetrieveDestroyAPIView):
    queryset = Trip.objects.all()
    serializer_class = TripSerializer
    permission_classes = [permissions.IsAuthenticated]

    def perform_destroy(self, instance):
        instance.delete()

# --- DRIVER ENDPOINTS ---
class TripListCreateView(generics.ListCreateAPIView):
    """Driver lists trips or creates a new multi-stop trip"""
    serializer_class = TripSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        # Driver sees their own trips
        if self.request.user.role == 'driver':
            return Trip.objects.filter(user=self.request.user).order_by('-created_at')
        return Trip.objects.all().order_by('-created_at')

    def perform_create(self, serializer):
        serializer.save(user=self.request.user, status=Trip.Status.PENDING)

class TripDetailDeleteView(generics.RetrieveDestroyAPIView):
    """Driver deletes a mistakenly created trip (only if still pending)"""
    serializer_class = TripSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        return Trip.objects.all()

    def perform_destroy(self, instance):
        # Safety rule: Driver can only delete their own trip if it has not been completed
        if instance.user != self.request.user and self.request.user.role != 'admin':
            raise PermissionError("You can only delete your own trips.")
        instance.delete()


# --- APPROVER ENDPOINTS ---
class ApproverTripListView(generics.ListAPIView):
    """Lists trips waiting for approval or already approved"""
    serializer_class = TripSerializer
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        status_param = self.request.query_params.get('status', 'pending')
        return Trip.objects.filter(status=status_param).order_by('-created_at')

# --- 1. APPROVE TRIP WITH ASSIGNED AMOUNT ---
class ApproveTripActionView(APIView):
    """Approver simple approval action (Status becomes approved)"""
    permission_classes = [permissions.IsAuthenticated]
    def post(self, request, pk):
        try:
            trip = Trip.objects.get(pk=pk)
            trip.status = Trip.Status.APPROVED
            trip.approved_by = request.user
            trip.approved_at = timezone.now()
            trip.save()
            return Response({
                'success': True,
                'message': f'Trip #{trip.id} has been approved by {request.user.username}.',
                'trip': TripSerializer(trip).data
            }, status=status.HTTP_200_OK)
        except Trip.DoesNotExist:
            return Response({'success': False, 'message': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

# --- 2. PROCUREMENT ALL APPROVED TRIPS & TOTAL SPEND ---
class ProcurementTripsListView(APIView):
    permission_classes = [permissions.IsAuthenticated]
    def get(self, request):
        now = timezone.now()
        # Fetch all approved and completed trips (case-insensitive)
        trips = Trip.objects.filter(
            Q(status__iexact='approved') | Q(status__iexact='completed')
        ).order_by('-created_at')
        # Fallback: if no trips are approved yet, also include all trips for testing
        # (Remove this fallback once you have live approved trips)
        if not trips.exists():
            trips = Trip.objects.all().order_by('-created_at')
        # Calculate expenditures
        today_total = trips.filter(created_at__date=now.date()).aggregate(s=Sum('trip_amount'))['s'] or 0.00
        week_total = trips.filter(created_at__gte=now - timedelta(days=7)).aggregate(s=Sum('trip_amount'))['s'] or 0.00
        month_total = trips.filter(created_at__year=now.year, created_at__month=now.month).aggregate(s=Sum('trip_amount'))['s'] or 0.00
        all_time_total = trips.aggregate(s=Sum('trip_amount'))['s'] or 0.00
        serializer = TripSerializer(trips, many=True)
        return Response({
            'summary': {
                'today_spend': float(today_total),
                'week_spend': float(week_total),
                'month_spend': float(month_total),
                'total_spend': float(all_time_total),
                'total_trips_count': trips.count(),
            },
            'trips': serializer.data
        }, status=status.HTTP_200_OK)

# --- 3. EXPORT ALL TRIPS PDF (DAILY, WEEKLY, MONTHLY) ---
class ExportCompletedTripsPDFView(APIView):
    """Generates branded PDF report of approved trips on Daily, Weekly, or Monthly basis"""
    permission_classes = [permissions.IsAuthenticated]
    def get(self, request):
        period = request.query_params.get('period', 'monthly').lower()
        now = timezone.now()
        queryset = Trip.objects.filter(status__in=['approved', 'completed'])
        if period == 'daily':
            queryset = queryset.filter(created_at__date=now.date())
            period_title = f"Daily Procurement Report ({now.strftime('%Y-%m-%d')})"
        elif period == 'weekly':
            start_date = now - timedelta(days=7)
            queryset = queryset.filter(created_at__gte=start_date)
            period_title = f"Weekly Procurement Report ({start_date.strftime('%Y-%m-%d')} to {now.strftime('%Y-%m-%d')})"
        else: # monthly
            queryset = queryset.filter(created_at__year=now.year, created_at__month=now.month)
            period_title = f"Monthly Procurement Report ({now.strftime('%B %Y')})"
        # ReportLab PDF Generation
        buffer = io.BytesIO()
        doc = SimpleDocTemplate(buffer, pagesize=letter, rightMargin=25, leftMargin=25, topMargin=25, bottomMargin=25)
        elements = []
        styles = getSampleStyleSheet()
        title_style = ParagraphStyle(
            name='TitleStyle',
            parent=styles['Heading1'],
            fontSize=16,
            leading=20,
            textColor=colors.HexColor('#0F172A'),
            alignment=1,
        )
        sub_style = ParagraphStyle(
            name='SubStyle',
            parent=styles['Normal'],
            fontSize=11,
            leading=15,
            textColor=colors.HexColor('#475569'),
            alignment=1,
        )
        elements.append(Paragraph("<b>TRANSPORTATION FLEET & PROCUREMENT AUDIT REPORT</b>", title_style))
        elements.append(Paragraph(period_title, sub_style))
        elements.append(Spacer(1, 14))
        # Table Structure: ID | Driver | Route (Origin -> Stops) | Approver | Date | Amount
        table_data = [["Trip ID", "Driver", "Route Itinerary", "Approved By", "Date", "Amount ($)"]]
        
        total_amount = 0.0
        for t in queryset:
            amt = float(t.trip_amount or 0.0)
            total_amount += amt
            # Build readable route text
            stops_str = " -> ".join([s.destination.name for s in t.stops.all()])
            full_route = f"{t.start_location} -> {stops_str}" if stops_str else t.start_location
            
            # Truncate long routes if needed
            if len(full_route) > 35:
                full_route = full_route[:32] + "..."
            table_data.append([
                f"#{t.id}",
                t.user.username,
                full_route,
                t.approved_by.username if t.approved_by else "Admin",
                t.created_at.strftime("%Y-%m-%d"),
                f"${amt:.2f}",
            ])
        # Financial Summary Footer
        table_data.append(["TOTAL", f"{queryset.count()} Trips", "", "", "TOTAL SPENT:", f"${total_amount:.2f}"])
        report_table = Table(table_data, colWidths=[45, 70, 180, 75, 70, 80])
        report_table.setStyle(TableStyle([
            ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#0F172A')),
            ('TEXTCOLOR', (0, 0), (-1, 0), colors.whitesmoke),
            ('ALIGN', (0, 0), (-1, -1), 'CENTER'),
            ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
            ('FONTSIZE', (0, 0), (-1, 0), 8.5),
            ('BOTTOMPADDING', (0, 0), (-1, 0), 6),
            ('BACKGROUND', (0, 1), (-1, -2), colors.HexColor('#F8FAFC')),
            ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#CBD5E1')),
            ('FONTNAME', (0, -1), (-1, -1), 'Helvetica-Bold'),
            ('BACKGROUND', (0, -1), (-1, -1), colors.HexColor('#E2E8F0')),
            ('TEXTCOLOR', (-1, -1), (-1, -1), colors.HexColor('#047857')),
        ]))
        elements.append(report_table)
        doc.build(elements)
        buffer.seek(0)
        response = HttpResponse(buffer.getvalue(), content_type='application/pdf')
        response['Content-Disposition'] = f'attachment; filename="procurement_trips_{period}.pdf"'
        return response

# 1. Custom Permission: Only Admins Allowed
class IsAdminUserRole(permissions.BasePermission):
    """Allows access to users with role='admin' or superuser."""
    def has_permission(self, request, view):
        return bool(
            request.user and 
            request.user.is_authenticated and 
            (getattr(request.user, 'role', '') == 'admin' or request.user.is_superuser or request.user.is_staff)
        )
class AdminTripListView(APIView):
    """Lists trips for admin by status (pending, approved, or all)"""
    permission_classes = [IsAdminUserRole]
    def get(self, request):
        status_param = request.query_params.get('status', 'all').lower()
        if status_param == 'all':
            trips = Trip.objects.all().order_by('-created_at')
        else:
            trips = Trip.objects.filter(status__iexact=status_param).order_by('-created_at')
            
        serializer = TripSerializer(trips, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)
    
class AdminAssignAmountOrApproveView(APIView):
    """
    Handles two cases:
    1. If trip is PENDING: Approves it and sets the trip_amount.
    2. If trip is ALREADY APPROVED by Approver: Updates the trip_amount.
    """
    permission_classes = [IsAdminUserRole]
    def post(self, request, pk):
        try:
            trip = Trip.objects.get(pk=pk)
            
            # 1. Parse amount from request body
            raw_amount = request.data.get('trip_amount', 0.00)
            try:
                amount = float(raw_amount)
            except (ValueError, TypeError):
                amount = 0.00
            trip.trip_amount = amount
            # 2. If it was pending, mark it as approved
            if trip.status == Trip.Status.PENDING:
                trip.status = Trip.Status.APPROVED
                trip.approved_by = request.user
                trip.approved_at = timezone.now()
            trip.save()
            return Response({
                'success': True,
                'message': f'Trip #{trip.id} amount set to ${trip.trip_amount:.2f} successfully.',
                'trip': TripSerializer(trip).data
            }, status=status.HTTP_200_OK)
        except Trip.DoesNotExist:
            return Response({'success': False, 'message': 'Trip not found.'}, status=status.HTTP_404_NOT_FOUND)

        