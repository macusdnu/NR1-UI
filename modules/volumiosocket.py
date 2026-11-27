"""Thin Socket.IO client for the Volumio backend.

Replaces the unmaintained ``socketIO-client`` package while keeping the same
small interface used by the UI (``on``, ``emit``, ``wait``).

Volumio's backend runs a Socket.IO 2.x server (Engine.IO protocol v3), which is
spoken by python-socketio 4.x / python-engineio 3.x. Newer python-socketio
releases (5.x) only talk to Socket.IO 3.x/4.x servers, so the versions are
pinned in requirements.txt.
"""
import time

import socketio


class VolumioSocket:
    def __init__(self, host='localhost', port=3000, retry_delay=2.0):
        self._url = 'http://{}:{}'.format(host, port)
        self._client = socketio.Client(reconnection=True, reconnection_delay=1,
                                       reconnection_delay_max=5)
        while True:
            try:
                self._client.connect(self._url)
                break
            except socketio.exceptions.ConnectionError as error:
                print('Volumio not reachable at {} ({}), retrying...'.format(self._url, error))
                time.sleep(retry_delay)

    def on(self, event, handler):
        self._client.on(event, handler)

    def emit(self, event, data=None):
        if data is None:
            self._client.emit(event)
        else:
            self._client.emit(event, data)

    def wait(self):
        self._client.wait()
