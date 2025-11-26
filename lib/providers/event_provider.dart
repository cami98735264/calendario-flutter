import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/event.dart';

class EventProvider extends ChangeNotifier {
  final Map<DateTime, List<Event>> _events = {};
  static const String _storageKey = 'calendar_events';

  Map<DateTime, List<Event>> get events => _events;

  EventProvider() {
    _loadEvents();
  }

  List<Event> getEventsForDay(DateTime day) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return _events[normalizedDay] ?? [];
  }

  void addEvent(Event event) {
    final normalizedDay = DateTime(event.date.year, event.date.month, event.date.day);
    
    if (_events[normalizedDay] == null) {
      _events[normalizedDay] = [];
    }
    
    _events[normalizedDay]!.add(event);
    _saveEvents();
    notifyListeners();
  }

  void updateEvent(String eventId, Event updatedEvent) {
    // Find and remove the old event
    for (var dateKey in _events.keys) {
      final eventList = _events[dateKey]!;
      final index = eventList.indexWhere((e) => e.id == eventId);
      
      if (index != -1) {
        eventList.removeAt(index);
        if (eventList.isEmpty) {
          _events.remove(dateKey);
        }
        break;
      }
    }
    
    // Add the updated event
    addEvent(updatedEvent);
  }

  void deleteEvent(String eventId) {
    for (var dateKey in _events.keys) {
      final eventList = _events[dateKey]!;
      eventList.removeWhere((e) => e.id == eventId);
      
      if (eventList.isEmpty) {
        _events.remove(dateKey);
      }
    }
    
    _saveEvents();
    notifyListeners();
  }

  Event? getEventById(String eventId) {
    for (var eventList in _events.values) {
      for (var event in eventList) {
        if (event.id == eventId) {
          return event;
        }
      }
    }
    return null;
  }

  List<Event> getAllEvents() {
    final allEvents = <Event>[];
    for (var eventList in _events.values) {
      allEvents.addAll(eventList);
    }
    // Sort by date
    allEvents.sort((a, b) => a.date.compareTo(b.date));
    return allEvents;
  }

  Future<void> _loadEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? eventsJson = prefs.getString(_storageKey);
      
      if (eventsJson != null) {
        final List<dynamic> decoded = jsonDecode(eventsJson);
        _events.clear();
        
        for (var eventJson in decoded) {
          final event = Event.fromJson(eventJson);
          final normalizedDay = DateTime(
            event.date.year,
            event.date.month,
            event.date.day,
          );
          
          if (_events[normalizedDay] == null) {
            _events[normalizedDay] = [];
          }
          _events[normalizedDay]!.add(event);
        }
        
        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading events: $e');
      }
    }
  }

  Future<void> _saveEvents() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final allEvents = getAllEvents();
      final eventsJson = jsonEncode(
        allEvents.map((event) => event.toJson()).toList(),
      );
      await prefs.setString(_storageKey, eventsJson);
    } catch (e) {
      if (kDebugMode) {
        print('Error saving events: $e');
      }
    }
  }
}
