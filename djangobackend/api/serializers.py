# trips/serializers.py
from rest_framework import serializers
from .models import Trip, TripStop, Location

class LocationSerializer(serializers.ModelSerializer):
    class Meta:
        model = Location
        fields = ['id', 'name']

class TripStopSerializer(serializers.ModelSerializer):
    destination_name = serializers.ReadOnlyField(source='destination.name')
    class Meta:
        model = TripStop
        fields = ['id', 'destination_name', 'stop_order', 'is_final']
# class TripSerializer(serializers.ModelSerializer):
#     user = serializers.ReadOnlyField(source='user.username')
#     approved_by_name = serializers.ReadOnlyField(source='approved_by.username')
#     stops = TripStopSerializer(many=True, read_only=True)
#     destinations = serializers.ListField(child=serializers.CharField(), write_only=True, required=False)
#     stops_count = serializers.IntegerField(source='total_stops', read_only=True)
#     add_destination = serializers.SerializerMethodField()
#     class Meta:
#         model = Trip
#         fields = [
#             'id',
#             'user',
#             'start_location',
#             'destinations',
#             'stops',
#             'stops_count',
#             'add_destination',
#             'remarks',
#             'status',
#             'trip_amount',
#             'approved_by_name',
#             'approved_at',
#             'created_at'
#         ]
#         read_only_fields = ['id', 'user', 'status', 'approved_by_name', 'approved_at', 'created_at']
#     def get_add_destination(self, obj):
#         last_stop = obj.stops.last()
#         if last_stop:
#             return {'name': last_stop.destination.name}
#         return {'name': 'Multiple Destinations'}
#     def create(self, validated_data):
#         destination_names = validated_data.pop('destinations', [])
#         if not destination_names:
#             raise serializers.ValidationError({'destinations': 'At least one destination is required.'})
#         trip = Trip.objects.create(**validated_data)
#         total = len(destination_names)
#         for index, dest_name in enumerate(destination_names):
#             clean_name = dest_name.strip()
#             if clean_name:
#                 location, _ = Location.objects.get_or_create(name=clean_name)
#                 TripStop.objects.create(
#                     trip=trip,
#                     destination=location,
#                     stop_order=index + 1,
#                     is_final=(index == total - 1)
#                 )
#         return trip


class TripSerializer(serializers.ModelSerializer):
    user = serializers.ReadOnlyField(source='user.username')
    stops = TripStopSerializer(many=True, read_only=True)
    destinations = serializers.ListField(child=serializers.CharField(), write_only=True, required=False)
    stops_count = serializers.IntegerField(source='total_stops', read_only=True)
    add_destination = serializers.SerializerMethodField()
    class Meta:
        model = Trip
        fields = [
            'id',
            'user',
            'start_location',
            'destinations',
            'stops',
            'stops_count',
            'add_destination',
            'remarks',
            'status',
            'trip_amount',
            'created_at'
        ]
        read_only_fields = ['id', 'user', 'status', 'created_at']
    def get_add_destination(self, obj):
        last_stop = obj.stops.last()
        if last_stop:
            return {'name': last_stop.destination.name}
        return {'name': 'Multiple Destinations'}
    def create(self, validated_data):
        destination_names = validated_data.pop('destinations', [])
        trip = Trip.objects.create(**validated_data)
        if destination_names:
            total = len(destination_names)
            for index, dest_name in enumerate(destination_names):
                clean = dest_name.strip()
                if clean:
                    loc, _ = Location.objects.get_or_create(name=clean)
                    TripStop.objects.create(
                        trip=trip,
                        destination=loc,
                        stop_order=index + 1,
                        is_final=(index == total - 1)
                    )
        return trip



