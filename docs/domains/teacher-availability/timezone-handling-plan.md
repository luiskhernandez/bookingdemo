# Context-Aware Timezone Display Implementation Plan

## Problem Summary
The application needs **context-aware timezone display**:
- **Tutors viewing own calendar**: Should see times in their own timezone (as stored in database)
- **Students viewing tutor calendars**: Should see times converted to their own timezone
- **Clear context indicators**: Prevent confusion about which timezone is being displayed

## Current State Analysis

### What's Working
- ✅ Timezone storage (User, Tutor, and AvailabilityRule models have timezone fields)
- ✅ Backend UTC conversion (times stored correctly in UTC via AvailabilityService)
- ✅ Availability rules stored with tutor's timezone

### What's Broken
- ❌ Display logic always shows tutor's timezone to everyone
- ❌ No per-user timezone context setting
- ❌ No timezone conversion for viewers
- ❌ Students see tutor's local time without conversion

### Real-World Problem Example
**Spanish Teacher + Colombian Student:**
1. Teacher in Madrid sets availability: "10:00 AM - 12:00 PM"
2. System correctly stores in UTC (8:00-10:00 UTC)
3. Colombian student views calendar
4. Student sees: "10:00 AM - 12:00 PM"
5. Student thinks: "Great, 10 AM my time!"
6. Reality: It's actually **3:00-5:00 AM Colombian time**

## Solution Overview
Implement conditional timezone display logic based on the relationship between viewer and calendar owner, with smart dual-timezone display when helpful.

## Implementation Strategy

### 1. Timezone Helper Methods
**File**: `app/helpers/application_helper.rb`

**Add methods**:
```ruby
def display_timezone_for_calendar(tutor, current_user)
  if current_user&.tutor == tutor
    tutor.timezone || 'America/Bogota'  # Tutor sees own timezone
  else
    current_user&.timezone || 'UTC'     # Student sees own timezone
  end
end

def should_show_dual_timezone?(display_timezone, tutor_timezone)
  display_timezone != tutor_timezone
end

def format_time_with_context(time, display_timezone, tutor_timezone, show_dual)
  local_time = time.in_time_zone(display_timezone)

  if show_dual
    tutor_time = time.in_time_zone(tutor_timezone)
    "#{local_time.strftime('%I:%M %p')} (#{tutor_time.strftime('%I:%M %p')} #{tutor_timezone})"
  else
    local_time.strftime('%I:%M %p')
  end
end

def timezone_indicator_text(is_owner_view, display_timezone)
  if is_owner_view
    "Times shown in your timezone: #{display_timezone}"
  else
    "Times shown in your timezone: #{display_timezone}"
  end
end
```

### 2. Calendar View Logic Update
**File**: `app/views/tutor/calendar/show.html.erb`

**Changes needed**:

Add timezone detection at top of view:
```erb
<%
  display_timezone = display_timezone_for_calendar(@tutor, current_user)
  show_dual = should_show_dual_timezone?(display_timezone, @tutor.timezone)
  is_owner_view = current_user&.tutor == @tutor
%>
```

Replace current time display logic (around lines 128-149):
```erb
<!-- OLD CODE -->
<% local_start = slot[:start_time].in_time_zone(@tutor.timezone || 'America/Bogota') %>
<% local_end = slot[:end_time].in_time_zone(@tutor.timezone || 'America/Bogota') %>

<!-- NEW CODE -->
<% viewer_start = slot[:start_time].in_time_zone(display_timezone) %>
<% viewer_end = slot[:end_time].in_time_zone(display_timezone) %>
<% if show_dual %>
  <% tutor_start = slot[:start_time].in_time_zone(@tutor.timezone) %>
  <% tutor_end = slot[:end_time].in_time_zone(@tutor.timezone) %>
  <%= "#{viewer_start.strftime('%I:%M %p')} - #{viewer_end.strftime('%I:%M %p')}" %>
  <span class="text-xs text-gray-500">
    (<%= "#{tutor_start.strftime('%I:%M %p')} - #{tutor_end.strftime('%I:%M %p')} #{@tutor.timezone}" %>)
  </span>
<% else %>
  <%= "#{viewer_start.strftime('%I:%M %p')} - #{viewer_end.strftime('%I:%M %p')}" %>
<% end %>
```

Update timezone indicator (around line 158):
```erb
<!-- OLD CODE -->
<span class="text-gray-500">(<%= Time.zone.name %>)</span>

<!-- NEW CODE -->
<span class="text-gray-500">
  <%= timezone_indicator_text(is_owner_view, display_timezone) %>
</span>
```

### 3. UI Context Indicators

#### For Tutors (viewing own calendar)
- Header: "Your Availability Schedule"
- Timezone indicator: "Times shown in your timezone: Madrid"
- Simple time display: "10:00 AM - 12:00 PM"
- No dual timezone display needed

#### For Students (viewing tutor calendar)
- Header: "Coach Ana's Available Times"
- Timezone indicator: "Times shown in your timezone: Bogota"
- Dual time display when different: "3:00 AM - 5:00 AM (10:00 AM - 12:00 PM Madrid)"
- Single time display when same timezone: "10:00 AM - 12:00 PM"

### 4. Booking Process Enhancement
**File**: `app/views/bookings/show.html.erb`

**Changes needed**:
- Apply same context-aware timezone logic to booking details
- Show dual timezone in booking confirmations when different
- Add clear timezone context in booking flow

Update booking time display (around lines 153-158):
```erb
<%
  viewer_timezone = current_user&.timezone || 'UTC'
  tutor_timezone = @booking.tutor.timezone
  show_dual = viewer_timezone != tutor_timezone
%>

<dt class="text-sm font-medium text-gray-500">Date & Time</dt>
<dd class="mt-1 text-sm text-gray-900">
  <%= @booking.start_datetime.in_time_zone(viewer_timezone).strftime("%A, %B %d, %Y") %><br>
  <span class="font-medium">
    <%= @booking.start_datetime.in_time_zone(viewer_timezone).strftime("%I:%M %p") %> -
    <%= @booking.end_datetime.in_time_zone(viewer_timezone).strftime("%I:%M %p") %>
  </span>
  <span class="text-gray-500">(<%= viewer_timezone %>)</span>
  <% if show_dual %>
    <br>
    <span class="text-xs text-gray-500">
      Tutor time:
      <%= @booking.start_datetime.in_time_zone(tutor_timezone).strftime("%I:%M %p") %> -
      <%= @booking.end_datetime.in_time_zone(tutor_timezone).strftime("%I:%M %p") %>
      (<%= tutor_timezone %>)
    </span>
  <% end %>
</dd>
```

### 5. Edge Cases to Handle

#### No User Timezone Set
- Fall back to UTC or attempt browser detection
- Show clear message: "Please set your timezone in settings for accurate time display"

#### Anonymous Users (not logged in)
- Show times in tutor's timezone
- Add clear indicator: "Sign in to see times in your timezone"
- Consider adding JavaScript timezone detection

#### Same Timezone
- Don't show redundant dual display
- Keep interface clean and simple

#### Large Timezone Differences (>6 hours)
- Consider adding warning during booking
- "Note: This session is very early/late in your timezone"

## Example Scenarios

### Scenario 1: Spanish Tutor Views Own Calendar
- **User**: Tutor in Madrid timezone
- **Display**: "10:00 AM - 12:00 PM"
- **Indicator**: "Times shown in your timezone: Europe/Madrid"
- **Logic**: Uses tutor's database timezone, no conversion

### Scenario 2: Colombian Student Views Spanish Tutor Calendar
- **User**: Student in Bogota timezone
- **Display**: "3:00 AM - 5:00 AM (10:00 AM - 12:00 PM Madrid)"
- **Indicator**: "Times shown in your timezone: America/Bogota"
- **Logic**: Converts to student timezone, shows original as reference

### Scenario 3: Same Timezone
- **Users**: Both in same timezone
- **Display**: "10:00 AM - 12:00 PM"
- **Logic**: No dual display needed, clean single timezone

## Testing Strategy

### Unit Tests
Create test file: `spec/helpers/application_helper_spec.rb`
- Test helper methods with various timezone combinations
- Edge cases: nil timezones, invalid timezones
- Same vs different timezone detection

### Integration Tests
Create test file: `spec/features/timezone_display_spec.rb`
- Tutor viewing own calendar (displays tutor timezone)
- Student viewing tutor calendar (displays student timezone)
- Same timezone users (no dual display)
- Anonymous user viewing calendar

### System Tests
- End-to-end booking flow with timezone context
- Booking confirmation shows correct times for both parties
- Calendar navigation maintains proper timezone context
- Email notifications include appropriate timezone information

### Test Data Setup
```ruby
# Create test users with different timezones
madrid_tutor = create(:tutor, timezone: 'Europe/Madrid')
bogota_student = create(:user, timezone: 'America/Bogota')
same_tz_student = create(:user, timezone: 'Europe/Madrid')

# Create availability rules
create(:availability_rule,
  tutor: madrid_tutor,
  day_of_week: 1, # Monday
  minute_range: 600...720, # 10:00 AM - 12:00 PM
  timezone: 'Europe/Madrid'
)
```

## Performance Considerations

### Caching Strategy
- Cache timezone conversions where possible
- Use fragment caching for calendar views
- Consider memoization for repeated conversions

### Database Queries
- Ensure efficient loading of availability rules
- Avoid N+1 queries when loading multiple slots

### Frontend Optimization
- Consider client-side timezone conversion for dynamic updates
- Use JavaScript libraries like moment-timezone for browser-side handling

## Future Enhancements

### Phase 2 Improvements
1. **Browser Timezone Detection**: Auto-detect and suggest timezone to new users
2. **Timezone Preference Memory**: Remember user's timezone preference per device
3. **iCal/Google Calendar Export**: Include proper timezone information in calendar exports
4. **Recurring Availability**: Handle DST transitions correctly for recurring rules

### Phase 3 Advanced Features
1. **Smart Scheduling**: Suggest optimal times based on both timezones
2. **Timezone Change Notifications**: Alert users when tutor changes timezone
3. **Global Timezone Search**: Filter tutors by timezone compatibility
4. **Meeting Time Optimizer**: Find best overlap for different timezones

## Migration Notes

### Database Changes
No database schema changes required - timezone fields already exist.

### Data Migration
Existing bookings will continue to work as times are stored in UTC.

### Rollback Plan
If issues arise, can quickly revert to showing all times in tutor timezone by:
1. Reverting view changes
2. Keeping helper methods for future use
3. No data changes required

## Files to Modify Summary

1. **`app/helpers/application_helper.rb`**
   - Add timezone helper methods
   - Context-aware display logic

2. **`app/views/tutor/calendar/show.html.erb`**
   - Implement context-aware timezone display
   - Update timezone indicators
   - Add dual timezone display when needed

3. **`app/views/bookings/show.html.erb`**
   - Show booking times in viewer's timezone
   - Add dual timezone for clarity
   - Update timezone indicators

4. **Test Files**
   - `spec/helpers/application_helper_spec.rb` (new)
   - `spec/features/timezone_display_spec.rb` (new)
   - Update existing calendar and booking tests

## Expected Outcomes

- **Tutors**: See familiar times in their own timezone when managing availability
- **Students**: See converted times in their timezone when booking
- **Clear context**: Timezone indicators prevent confusion
- **Smart display**: Dual timezone only when helpful, clean single timezone otherwise
- **Booking clarity**: Both parties understand the actual meeting time
- **Reduced errors**: Fewer missed appointments due to timezone confusion

## Success Metrics

- Reduction in timezone-related booking errors
- Decrease in customer support tickets about wrong times
- Improved booking conversion rate for international students
- Positive user feedback on timezone clarity

## Implementation Timeline

1. **Day 1**: Implement helper methods and basic calendar view changes
2. **Day 2**: Update booking views and add edge case handling
3. **Day 3**: Write comprehensive tests
4. **Day 4**: Testing and bug fixes
5. **Day 5**: Documentation and deployment preparation

---

*Last Updated: September 2025*
*Status: Planning Complete, Ready for Implementation*