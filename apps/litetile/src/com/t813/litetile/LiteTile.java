package com.t813.litetile;

import android.service.quicksettings.Tile;
import android.service.quicksettings.TileService;
import java.io.File;

/** Quick Settings tile: flag file read by the t813tune root daemon (streamd.sh). */
public class LiteTile extends TileService {
    private File flag() { return new File(getFilesDir(), "lite"); }

    private void refresh() {
        Tile t = getQsTile();
        if (t == null) return;
        boolean on = flag().exists();
        t.setState(on ? Tile.STATE_ACTIVE : Tile.STATE_INACTIVE);
        t.setLabel("Lite display");
        if (android.os.Build.VERSION.SDK_INT >= 29) t.setSubtitle(on ? "75% res" : "Full res");
        t.updateTile();
    }

    @Override public void onStartListening() { refresh(); }

    @Override public void onClick() {
        File f = flag();
        try {
            if (f.exists()) f.delete(); else f.createNewFile();
            f.getParentFile().setExecutable(true, false);
        } catch (Exception ignored) { }
        refresh();
    }
}
