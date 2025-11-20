from flask import Flask, render_template_string

app = Flask(__name__)

html_template = """
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Clear Task - Stay Organized</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 0; padding: 0; background: #f4f4f4; }
        header { background: #4CAF50; color: white; padding: 2rem; text-align: center; }
        .features { display: flex; flex-wrap: wrap; justify-content: center; padding: 2rem; background: white; }
        .feature { flex: 1 1 300px; margin: 1rem; background: #e0f2f1; padding: 1.5rem; border-radius: 8px; box-shadow: 0 2px 4px rgba(0,0,0,0.1); }
        .cta { text-align: center; padding: 2rem; }
        .cta button { padding: 1rem 2rem; font-size: 1.2rem; background: #4CAF50; color: white; border: none; border-radius: 5px; cursor: pointer; }
        .cta button:hover { background: #45a049; }
        footer { text-align: center; padding: 1rem; background: #333; color: white; }
    </style>
</head>
<body>
    <header>
        <h1>Clear Task</h1>
        <p>Your ultimate planner app – Stay organized, stay focused.</p>
    </header>

    <section class="features">
        <div class="feature">
            <h2>Smart Task Management</h2>
            <p>Organize your day with to-do lists, deadlines, and reminders.</p>
        </div>
        <div class="feature">
            <h2>Sync Across Devices</h2>
            <p>Access your tasks anytime, anywhere – on mobile or desktop.</p>
        </div>
        <div class="feature">
            <h2>Minimalist Design</h2>
            <p>Focus on what matters with a clean and simple interface.</p>
        </div>
    </section>

    <section class="cta">
        <h2>Ready to Clear Your Tasks?</h2>
        <p>Download the app and take control of your schedule today!</p>
        <button onclick="window.location.href='https://example.com/download'">Download Now</button>
    </section>

    <footer>
        &copy; 2025 Clear Task. All rights reserved.
    </footer>
</body>
</html>
"""

@app.route('/')
def home():
    return render_template_string(html_template)

if __name__ == '__main__':
    app.run(debug=True)
