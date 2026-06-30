from rest_framework import viewsets
from django.db.models import Q, Case, When, Value, IntegerField
from .models import Task, Category
from .serializers import TaskSerializer, CategorySerializer

class CategoryViewSet(viewsets.ModelViewSet):
    queryset = Category.objects.all()
    serializer_class = CategorySerializer

class TaskViewSet(viewsets.ModelViewSet):
    serializer_class = TaskSerializer

    def get_queryset(self):
        queryset = Task.objects.all()
        
        # Filter by Category
        category_id = self.request.query_params.get('category')
        if category_id:
            queryset = queryset.filter(category_id=category_id)
            
        # Filter by completion status
        is_completed = self.request.query_params.get('is_completed')
        if is_completed is not None:
            queryset = queryset.filter(is_completed=is_completed.lower() == 'true')
            
        # Filter by priority
        priority = self.request.query_params.get('priority')
        if priority:
            queryset = queryset.filter(priority=priority)
            
        # Search query matching title or description
        search_query = self.request.query_params.get('search')
        if search_query:
            queryset = queryset.filter(
                Q(title__icontains=search_query) | 
                Q(description__icontains=search_query)
            )
            
        # Custom sorting logic
        ordering = self.request.query_params.get('ordering')
        if ordering:
            if ordering == 'due_date':
                queryset = queryset.order_by('due_date', '-created_at')
            elif ordering == 'priority':
                queryset = queryset.annotate(
                    priority_val=Case(
                        When(priority='high', then=Value(1)),
                        When(priority='medium', then=Value(2)),
                        When(priority='low', then=Value(3)),
                        default=Value(4),
                        output_field=IntegerField(),
                    )
                ).order_by('priority_val', '-created_at')
            elif ordering == 'created_at':
                queryset = queryset.order_by('-created_at')
            elif ordering == 'title':
                queryset = queryset.order_by('title')
        else:
            # Default sorting: incomplete first, then newly created first
            queryset = queryset.order_by('is_completed', '-created_at')

        return queryset