# djangobackend/test_fcm.py
import firebase_admin
from firebase_admin import credentials, messaging
import os

KEY_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "serviceAccountKey.json")

if not os.path.exists(KEY_PATH):
    print(f"❌ ERROR: Cannot find {KEY_PATH}! Make sure serviceAccountKey.json is in your djangobackend folder.")
    exit()

if not firebase_admin._apps:
    cred = credentials.Certificate(KEY_PATH)
    firebase_admin.initialize_app(cred)

def send_test_notification():
    print("🚀 Sending High Priority Notification to topic 'admin_approver_alerts'...")

    message = messaging.Message(
        notification=messaging.Notification(
            title="🚨 TEST ALERT: New Trip Created!",
            body="Driver 'driver1' submitted route: Tinkune ➔ Bhaktapur",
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
        topic="admin_approver_alerts",
    )

    try:
        response = messaging.send(message)
        print(f"✅ SUCCESS! Firebase delivered the message: {response}")
    except Exception as e:
        print(f"❌ FIREBASE ERROR: {e}")

if __name__ == "__main__":
    send_test_notification()