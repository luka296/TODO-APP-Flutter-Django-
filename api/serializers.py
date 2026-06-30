from rest_framework import serializers
from .models import Task, Category

class CategorySerializer(serializers.ModelSerializer):
    tasks_count = serializers.SerializerMethodField()

    class Meta:
        model = Category
        fields = ['id', 'name', 'color', 'icon', 'tasks_count']

    def get_tasks_count(self, obj):
        # Returns the total count of tasks in this category
        return obj.tasks.count()

class TaskSerializer(serializers.ModelSerializer):
    category_detail = CategorySerializer(source='category', read_only=True)

    class Meta:
        model = Task
        fields = [
            'id', 'title', 'description', 'is_completed', 
            'priority', 'due_date', 'category', 'category_detail', 
            'created_at', 'updated_at'
        ]