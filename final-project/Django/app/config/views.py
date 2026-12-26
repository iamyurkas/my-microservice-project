from django.db import connection, DatabaseError
from django.http import JsonResponse


def health_check(request):
    return JsonResponse({
        "status": "ok",
        "version": "final-project-v2"
    })


def readiness_check(request):
    try:
        with connection.cursor() as cursor:
            cursor.execute("SELECT 1")
            cursor.fetchone()

        return JsonResponse({
            "status": "ready",
            "database": "connected"
        })

    except DatabaseError:
        return JsonResponse({
            "status": "unavailable",
            "database": "disconnected"
        }, status=503)
