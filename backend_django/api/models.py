from django.db import models


class VotingResult(models.Model):
    session_id = models.CharField(max_length=64, unique=True)
    players = models.JSONField()
    category = models.CharField(max_length=120)
    suspected_impostor = models.CharField(max_length=120, blank=True)
    actual_impostor = models.CharField(max_length=120)
    votes = models.JSONField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ('-created_at',)

    def __str__(self):
        return f'{self.session_id}: {self.suspected_impostor}'
