from django.http import JsonResponse


def health_check(request):
    return JsonResponse({
        "status": "ok",
        "version": "lesson-8-9-gitops-test"
    })
