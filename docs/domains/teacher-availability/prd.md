# Teacher Availability Calendar - Product Requirements Document

## Executive Summary

This PRD outlines the requirements for implementing a teacher availability calendar system that allows tutors to manage their teaching schedule and enables students to book available time slots. This is a proof-of-concept MVP focusing on core functionality with performance optimization.

## Problem Statement

Teachers need a way to:
- Define when they are available for teaching sessions
- Prevent scheduling conflicts and double bookings
- Provide students with a clear view of available time slots

Students need to:
- View teacher availability easily
- Book sessions without conflicts
- Have confidence that their booked time is reserved

## Goals & Objectives

### Primary Goals
1. Enable teachers to set and manage their availability
2. Prevent scheduling conflicts and overlapping availability rules
3. Allow students to view and book available time slots
4. Optimize performance by avoiding pre-generation of all possible slots

### Success Metrics (MVP)
- Teachers can successfully create availability rules without overlaps
- System prevents double booking of the same time slot
- Calendar preview loads within 2 seconds
- No pre-generated slots stored in database

## User Stories

### Teacher Stories

**TA-001: Set Weekly Availability**
```
As a teacher
I want to set my weekly availability schedule
So that students know when they can book sessions with me
```

**TA-002: Prevent Overlapping Availability**
```
As a teacher
I want the system to prevent me from creating overlapping availability rules
So that my schedule remains conflict-free
```

**TA-003: Preview Availability Calendar**
```
As a teacher
I want to preview my availability calendar
So that I can verify my schedule is correctly configured
```

**TA-004: Manage Availability Rules**
```
As a teacher
I want to edit or remove my availability rules
So that I can adjust my schedule as needed
```

### Student Stories

**TA-005: View Teacher Availability**
```
As a student
I want to see a teacher's available time slots
So that I can choose a convenient time for my session
```

**TA-006: Book Available Slot**
```
As a student
I want to book an available time slot
So that I can reserve time with the teacher
```

## Functional Requirements

### Core Features

#### 1. Availability Management

**FR-001: Availability Rules**
- Teachers can create availability rules consisting of:
  - Day of week (Sunday through Saturday)
  - Start time (time without date)
  - End time (time without date)
  - Active/inactive status

**FR-002: Overlap Prevention**
- System validates that new availability rules don't overlap with existing ones
- Overlap check considers same day and overlapping time ranges
- Clear error messages when overlap is detected

**FR-003: Calendar Association**
- Each tutor automatically has availability calendar capability
- No separate calendar entity needed (virtual concept)

#### 2. Calendar Preview

**FR-004: Week View Display**
- Show availability in weekly calendar format
- Display available time blocks visually
- Navigate between weeks
- Show current week by default

**FR-005: Dynamic Slot Generation**
- Generate time slots on-demand (not pre-stored)
- Show slots for configurable future period (default: 2 weeks)
- Respect timezone configuration (America/Bogota)

#### 3. Booking System

**FR-006: Slot Booking**
- Students can book available time slots
- System prevents double booking of same slot
- Immediate confirmation of successful booking

**FR-007: Booking Validation**
- Check slot availability before confirming booking
- Validate against teacher's availability rules
- Prevent conflicts with existing bookings

### Non-Functional Requirements

#### Performance

**NFR-001: Response Time**
- Calendar preview loads in < 2 seconds
- Availability rule creation responds in < 1 second
- Booking confirmation in < 2 seconds

**NFR-002: Scalability**
- Support 100+ teachers with availability rules
- Handle 1000+ bookings without performance degradation
- Efficient database queries with proper indexing

#### Usability

**NFR-003: User Interface**
- Simple, intuitive availability rule creation
- Clear calendar visualization
- Mobile-responsive design
- Immediate feedback on actions

#### Reliability

**NFR-004: Data Integrity**
- No double bookings possible
- No overlapping availability rules
- Consistent state across concurrent operations

## Technical Constraints

1. **No Pre-generated Slots**: Slots must be calculated dynamically to optimize storage
2. **Rails Stack**: Use existing Rails 8.0, Stimulus, and Turbo setup
3. **PostgreSQL**: Leverage PostgreSQL for data storage and constraints
4. **No External Calendar APIs**: MVP should work standalone
5. **Timezone**: Use configured America/Bogota timezone

## Out of Scope (MVP)

- Recurring booking exceptions
- Integration with external calendars (Google, Outlook)
- Email notifications for bookings
- Payment processing
- Cancellation and rescheduling workflows
- Teacher vacation/holiday management
- Multiple timezone support per user
- Booking duration customization
- Group sessions

## Data Model Overview

### Entities

**Availability**
- Stores teacher availability rules
- Links to existing Tutor model
- Contains day, start_time, end_time

**Booking**
- Stores confirmed bookings
- Links tutor and student (User)
- Contains specific date and time

### Relationships
- Tutor has many Availabilities
- Tutor has many Bookings
- Student (User) has many Bookings

## User Interface Mockups

### Teacher Availability Management
```
+----------------------------------+
| My Availability                  |
+----------------------------------+
| Add Availability Rule            |
| [Day ▼] [Start Time] [End Time]  |
| [+ Add Rule]                     |
|                                  |
| Current Rules:                   |
| Mon 09:00-12:00 [Edit] [Delete]  |
| Mon 14:00-18:00 [Edit] [Delete]  |
| Wed 10:00-13:00 [Edit] [Delete]  |
+----------------------------------+
```

### Calendar Preview (Week View)
```
+----------------------------------------+
| < Week of Nov 18-24, 2024 >            |
+----------------------------------------+
|     | Mon | Tue | Wed | Thu | Fri     |
|-----|-----|-----|-----|-----|---------|
| 9am | [A] |     | [A] |     | [A]     |
| 10am| [A] |     | [A] | [B] | [A]     |
| 11am| [A] |     | [A] | [B] | [A]     |
| 2pm | [A] |     |     | [A] |         |
| 3pm | [A] |     |     | [A] |         |
+----------------------------------------+
[A] = Available, [B] = Booked
```

## Implementation Phases

### Phase 1: Data Foundation
- Create Availability model and migrations
- Create Booking model and migrations
- Setup associations and validations

### Phase 2: Availability Management
- CRUD operations for availability rules
- Overlap prevention logic
- Teacher availability UI

### Phase 3: Calendar & Booking
- Calendar preview implementation
- Dynamic slot generation
- Booking creation and validation

## Success Criteria

1. Teacher can create non-overlapping availability rules
2. System generates available slots dynamically
3. Students can view and book available slots
4. No double bookings occur
5. Performance targets are met

## Risks & Mitigation

| Risk | Impact | Mitigation |
|------|--------|------------|
| Complex overlap logic | High | Thorough testing, clear validation messages |
| Performance with many rules | Medium | Database indexing, caching strategy |
| Timezone confusion | Medium | Consistent UTC storage, clear display |
| Concurrent booking conflicts | High | Database constraints, transaction locks |

## Future Enhancements

- Recurring exceptions for holidays
- External calendar sync
- Automated reminders
- Advanced booking rules (max per day, buffer time)
- Teacher dashboard with analytics
- Student booking history
- Waitlist functionality