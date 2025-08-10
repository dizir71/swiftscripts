import os
from google.oauth2.credentials import Credentials
from google_auth_oauthlib.flow import InstalledAppFlow
from google.auth.transport.requests import Request
from googleapiclient.discovery import build

SCOPES = ['https://www.googleapis.com/auth/drive.metadata.readonly']

def authenticate_google_drive():
    creds = None
    if os.path.exists('token.json'):
        creds = Credentials.from_authorized_user_file('token.json', SCOPES)
    if not creds or not creds.valid:
        if creds and creds.expired and creds.refresh_token:
            creds.refresh(Request())
        else:
            flow = InstalledAppFlow.from_client_secrets_file('credentials.json', SCOPES)
            creds = flow.run_local_server(port=8080)
        with open('token.json', 'w') as token:
            token.write(creds.to_json())
    return creds

def main():
    creds = authenticate_google_drive()
    service = build('drive', 'v3', credentials=creds)

    results = service.files().list(pageSize=10, fields="files(id, name)").execute()
    items = results.get('files', [])

    print("Dateien auf deinem Drive:")
    for item in items:
        print(f"{item['name']} ({item['id']})")

if __name__ == "__main__":
    main()
