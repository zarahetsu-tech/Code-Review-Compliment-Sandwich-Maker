## Description

This PR introduces two core smart contracts for the Code-Review-Compliment-Sandwich-Maker system, implementing automated feedback routing and approval timing prediction functionality.

## Changes

### New Contracts

**nit-pick-navigator.clar** (274 lines)
- Routes PR feedback to appropriate severity levels with intelligent prioritization
- Manages compliment templates for wrapping constructive criticism
- Implements routing rules based on severity (minor, moderate, major, critical)
- Tracks feedback entries with metadata (author, content, category, timestamp)
- Provides user preference management for feedback delivery
- Includes comprehensive statistics tracking

**LGTM-latency-predictor.clar** (357 lines)
- Forecasts approval timing based on historical patterns and lunch schedules
- Records approval data with temporal information (weekday, hour, response time)
- Creates predictions with confidence levels based on available data
- Manages reviewer statistics and preferences
- Tracks time-slot effectiveness for different days and hours
- Calculates prediction accuracy metrics

## Implementation Details

### Data Structures
- Multiple maps for storing feedback, predictions, statistics, and preferences
- Efficient lookup mechanisms using unique IDs
- Temporal data modeling for pattern analysis

### Key Features
- **Feedback Management**: Create, route, and track code review feedback
- **Template System**: Customizable praise templates for various scenarios
- **Prediction Engine**: Statistical modeling for approval timing
- **Preference Handling**: User-specific settings for both reviewers and requesters
- **Analytics**: Comprehensive tracking of usage patterns and accuracy

### Security Considerations
- Owner-restricted administrative functions
- Input validation on all public functions
- Read-only functions for safe data access
- Proper error handling with descriptive error codes

## Testing

Both contracts pass `clarinet check` with valid Clarity syntax. Test files have been generated and are ready for implementation.

## Technical Specifications

- **Language**: Clarity
- **Framework**: Clarinet
- **Total Lines**: 631 lines of contract code
- **Public Functions**: 15 (8 in nit-pick-navigator, 7 in LGTM-latency-predictor)
- **Read-Only Functions**: 16 total
- **Constants**: 23 defined across both contracts

## Dependencies

No cross-contract calls or external dependencies. Both contracts are self-contained and operate independently.

## Future Enhancements

- Integration between contracts for holistic feedback management
- Advanced prediction algorithms using more historical data
- Template recommendation based on feedback patterns
- Real-time notification system integration

## Checklist

- [x] Contracts implemented with clean Clarity syntax
- [x] Both contracts exceed 150 lines
- [x] Syntax validated with `clarinet check`
- [x] No cross-contract calls or trait usage
- [x] Proper error handling implemented
- [x] Read-only functions for data access
- [x] Test files generated
- [x] Documentation complete
