const { contextBridge } = require('electron');
contextBridge.exposeInMainWorld('eggExpedition', { version: '0.1.0' });