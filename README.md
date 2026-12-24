# TinyTasks

TinyTasks is an iPhone app that helps you break a big project into small, manageable tasks. Add a time estimate to each task, then check things off to see your progress and how much time you have left.

## Screenshots

| Light mode | Dark mode |
| --- | --- |
| ![Kyoto trip in light mode, with two of four tasks complete and 1 hour 45 minutes left](screenshots/light.png) | ![The same Kyoto trip in dark mode, with completed tasks checked and crossed out](screenshots/dark.png) |

## How it works

- **Plan a project.** Give it a name, add a description, and choose a date and time.
- **Break it down.** Add tasks with optional estimates in minutes. Swipe right to edit a task.
- **Track progress.** Tap a task to complete or reopen it. The progress bar and remaining time update as you go.
- **Remove items.** Swipe left to delete a task or project. TinyTasks asks for confirmation before deleting a project and its tasks.

Only unfinished tasks count toward remaining time. A plus sign means some unfinished tasks still need estimates. If no unfinished task has an estimate, only the task count appears.

## About the project

TinyTasks was my first app. I started with a simple to-do list tutorial and built on it to help me plan larger projects. It's written in Swift using UIKit and stores projects and tasks locally with Realm.
