@echo off
cd /d "%~dp0"
start http://127.0.0.1:5000/
"C:\Users\mysic\AppData\Local\Python\pythoncore-3.14-64\python.exe" app.py
pause