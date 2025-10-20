# Pet-Care-Scheduler

A comprehensive smart contract system for managing pet care activities, scheduling, and tracking built on the Stacks blockchain using Clarity.

## Overview

Pet-Care-Scheduler is a decentralized application that helps pet owners track their pets' daily activities, schedule important appointments, and maintain comprehensive care logs. The system consists of two main smart contracts that work together to provide a complete pet care management solution.

## Features

### Care Logger Contract
- **Daily Activity Logging**: Track feeding times, walks, playtime, and other daily activities
- **Activity History**: Maintain a complete history of all pet activities
- **Pet Registration**: Register multiple pets with detailed information
- **Activity Types**: Support for various activity types (feeding, walking, playing, grooming, etc.)
- **Timestamps**: Automatic timestamping of all activities
- **Owner Management**: Multi-pet owner support

### Appointment Tracker Contract
- **Veterinary Appointments**: Schedule and track vet visits
- **Medication Reminders**: Set up medication schedules and reminders
- **Appointment History**: Maintain complete appointment records
- **Status Tracking**: Track appointment statuses (scheduled, completed, cancelled)
- **Recurring Appointments**: Support for recurring vet visits and medication schedules
- **Notification System**: Alert system for upcoming appointments

## Smart Contracts

### 1. Care-Logger (`care-logger.clar`)
Handles daily pet activity logging and management:
- Pet registration and profile management
- Activity logging with timestamps
- Activity history queries
- Multi-pet support per owner
- Activity statistics and reporting

### 2. Appointment-Tracker (`appointment-tracker.clar`)
Manages appointments and medical schedules:
- Veterinary appointment scheduling
- Medication schedule management
- Appointment status tracking
- Reminder system
- Historical appointment records

## Technical Details

- **Blockchain**: Stacks
- **Language**: Clarity
- **Testing Framework**: Clarinet
- **Development Environment**: Local Clarinet setup

## Getting Started

### Prerequisites
- [Clarinet](https://docs.hiro.so/clarinet) installed
- Node.js and npm
- Git

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/dannycrosssss6-maker/Pet-Care-Scheduler.git
   cd Pet-Care-Scheduler
   ```

2. Install dependencies:
   ```bash
   npm install
   ```

3. Run tests:
   ```bash
   clarinet test
   ```

4. Check contract syntax:
   ```bash
   clarinet check
   ```

### Usage

The contracts provide the following main functions:

#### Care Logger Functions
- `register-pet`: Register a new pet
- `log-activity`: Record a daily activity
- `get-pet-info`: Retrieve pet information
- `get-activity-history`: Get activity history for a pet
- `get-daily-activities`: Get activities for a specific date

#### Appointment Tracker Functions
- `schedule-appointment`: Schedule a new appointment
- `update-appointment-status`: Update appointment status
- `add-medication-schedule`: Add medication reminders
- `get-upcoming-appointments`: Get upcoming appointments
- `get-appointment-history`: View appointment history

## Data Structures

### Pet Profile
- Pet ID (unique identifier)
- Pet name
- Species and breed
- Age/birth date
- Owner principal
- Registration timestamp

### Activity Log
- Activity ID
- Pet ID
- Activity type (feeding, walking, playing, etc.)
- Description
- Timestamp
- Duration

### Appointment Record
- Appointment ID
- Pet ID
- Appointment type (vet visit, vaccination, etc.)
- Scheduled date/time
- Status (scheduled, completed, cancelled)
- Notes
- Veterinarian/clinic information

## Development

### Project Structure
```
Pet-Care-Scheduler/
├── contracts/
│   ├── care-logger.clar
│   └── appointment-tracker.clar
├── tests/
│   ├── care-logger_test.ts
│   └── appointment-tracker_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
Run the test suite:
```bash
clarinet test
```

### Deployment
1. Configure your deployment settings in the appropriate network file (`settings/`)
2. Deploy using Clarinet:
   ```bash
   clarinet deployments apply -p stacks-devnet
   ```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For questions and support, please open an issue on the GitHub repository.

## Roadmap

- [ ] Web interface for pet owners
- [ ] Mobile app integration
- [ ] Veterinary clinic integration
- [ ] Advanced analytics and reporting
- [ ] Multi-language support
- [ ] Integration with pet health devices

## Acknowledgments

Built with Clarinet and the Stacks blockchain ecosystem.