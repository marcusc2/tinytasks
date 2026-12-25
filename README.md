# TinyTasks

TinyTasks is an iPhone app that helps you break a big project into small, manageable tasks. Add a time estimate to each task, then check things off to see your progress and how much time you have left.

## Screenshots

| Projects | New Project |
| --- | --- |
| ![Project list with progress](screenshots/projects-light.png) | ![New project with optional due date](screenshots/new-project-light.png) |

| Project Details | New Task |
| --- | --- |
| ![Kyoto checklist with two completed tasks](screenshots/light.png) | ![Add a 30-minute task](screenshots/add-task-light.png) |

<details>
<summary>View in dark mode</summary>

| Projects | New Project |
| --- | --- |
| ![Project list with progress](screenshots/projects-dark.png) | ![New project with optional due date](screenshots/new-project-dark.png) |

| Project Details | New Task |
| --- | --- |
| ![Kyoto checklist with two completed tasks](screenshots/dark.png) | ![Add a 30-minute task](screenshots/add-task-dark.png) |

</details>

## How it works

- **Plan a project.** Give it a name and add notes if you like. To set a deadline, tap **Add due date** and choose a date and time. Tap the date and choose **Clear** to remove it.
- **Break it down.** Tap **New Task**. Pick 5, 15, 30, or 60 minutes, type a custom estimate, or leave it blank. Tap a task name to edit it. Swipe right on a project to edit it.
- **Track progress.** Tap the circle beside a task to complete or reopen it. Tap **Completed** to collapse or expand finished tasks. Each project’s ring shows how much is complete.
- **Remove items.** Swipe left to delete a task or project. Tap **Undo** to restore the last deleted task while the toolbar is visible. Deleting a project and its tasks requires confirmation.

Only unfinished tasks count toward remaining time. A plus sign means some unfinished tasks still need estimates. If no unfinished task has an estimate, only the task count appears.

## About the project

TinyTasks was my first app. I started with a simple to-do list tutorial and built on it to help me plan larger projects. It's written in Swift using UIKit and stores projects and tasks locally with Realm.
