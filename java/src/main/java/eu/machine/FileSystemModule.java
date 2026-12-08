package eu.machine;

import eu.Sequence;
import eu.VM;
import eu.Value;

import java.io.IOException;
import java.io.RandomAccessFile;
import java.nio.file.DirectoryStream;
import java.nio.file.FileStore;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.nio.file.attribute.BasicFileAttributes;
import java.nio.file.attribute.PosixFilePermission;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashSet;
import java.util.List;
import java.util.Set;
import java.util.stream.Stream;

/**
 * File-system, directory, file-lock, and disk-space machine module.
 */
public final class FileSystemModule implements MachineModule {

    private static final int[] IDS = {19, 20, 22, 23, 27, 28, 29, 30, 31, 32, 34, 60, 61, 62, 63};

    @Override
    public int[] handledIds() {
        return IDS;
    }

    @Override
    public Value execute(int funcId, Value arg, VM vm, int destAbsReg) {
        Value[] outRes = { Value.fromInt(0) };
        dispatch(funcId, arg, outRes, vm);
        return outRes[0];
    }

    private void dispatch(int funcId, Value arg, Value[] outRes, VM vm) {
        switch (funcId) {
            case 19 -> { // M_SEEK: `{fn, pos}`
                if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    long fn = arg.asSeq().get(0).toIntCoerce();
                    long pos = arg.asSeq().get(1).toIntCoerce();
                    RandomAccessFile raf = vm.getOpenFiles().get(fn);
                    if (raf != null) {
                        try {
                            if (pos == -1) raf.seek(raf.length());
                            else raf.seek(pos);
                            outRes[0] = Value.fromInt(0);
                            return;
                        } catch (IOException ignored) {}
                    }
                }
                outRes[0] = Value.fromInt(1);
                return;
            }
            case 20 -> { // M_WHERE: `fn`
                RandomAccessFile raf = vm.getOpenFiles().get(arg.toIntCoerce());
                if (raf != null) {
                    try {
                        outRes[0] = Value.fromInt(raf.getFilePointer());
                        return;
                    } catch (IOException ignored) {}
                }
                outRes[0] = Value.fromInt(-1);
                return;
            }
            case 22 -> { // M_DIR: `path`
                String pathStr = arg.toUtf8String();
                if (pathStr.isEmpty()) pathStr = ".";
                Path p = vm.resolvePath(pathStr);
                if (!Files.exists(p)) {
                    outRes[0] = Value.fromInt(-1);
                    return;
                }
                if (Files.isDirectory(p)) {
                    Sequence list = new Sequence();
                    list.addElement(makeDirEntryWithName(p, "."));
                    Path parent = p.toAbsolutePath().getParent();
                    list.addElement(makeDirEntryWithName(parent != null ? parent : p, ".."));
                    try (DirectoryStream<Path> ds = Files.newDirectoryStream(p)) {
                        for (Path child : ds) {
                            list.addElement(makeDirEntry(child));
                        }
                    } catch (IOException e) {
                        outRes[0] = Value.fromInt(-1);
                        return;
                    }
                    outRes[0] = Value.fromSeq(list);
                } else {
                    Sequence list = new Sequence(1);
                    list.setElement(0, makeDirEntry(p));
                    outRes[0] = Value.fromSeq(list);
                }
                return;
            }
            case 23 -> { // M_CURRENT_DIR
                outRes[0] = Value.fromString(vm.getCurrentWorkingDir().toString());
                return;
            }
            case 27 -> { // M_CREATE_DIRECTORY: path or {path, mode} or {path, mode, mkparent}
                String pathStr;
                int mode = -1;
                boolean mkparent = true;
                if (arg.isSeq() && arg.asSeq().size() > 0 && arg.asSeq().get(0).isSeq()) {
                    pathStr = arg.asSeq().get(0).toUtf8String();
                    if (arg.asSeq().size() >= 2 && arg.asSeq().get(1).isAtom()) {
                        mode = (int) arg.asSeq().get(1).toIntCoerce();
                    }
                    if (arg.asSeq().size() >= 3 && arg.asSeq().get(2).isAtom()) {
                        mkparent = arg.asSeq().get(2).toIntCoerce() != 0;
                    }
                } else {
                    pathStr = arg.toUtf8String();
                }
                if (pathStr.isEmpty() || pathStr.equals(".") || pathStr.equals("..") || pathStr.endsWith("/..") || pathStr.endsWith("/.")) {
                    outRes[0] = Value.fromInt(0);
                    return;
                }
                try {
                    Path p = vm.resolvePath(pathStr);
                    if (mkparent) {
                        Files.createDirectories(p);
                    } else {
                        Files.createDirectory(p);
                    }
                    if (mode != -1) {
                        try {
                            Set<PosixFilePermission> perms = new HashSet<>();
                            if ((mode & 0400) != 0) perms.add(PosixFilePermission.OWNER_READ);
                            if ((mode & 0200) != 0) perms.add(PosixFilePermission.OWNER_WRITE);
                            if ((mode & 0100) != 0) perms.add(PosixFilePermission.OWNER_EXECUTE);
                            if ((mode & 0040) != 0) perms.add(PosixFilePermission.GROUP_READ);
                            if ((mode & 0020) != 0) perms.add(PosixFilePermission.GROUP_WRITE);
                            if ((mode & 0010) != 0) perms.add(PosixFilePermission.GROUP_EXECUTE);
                            if ((mode & 0004) != 0) perms.add(PosixFilePermission.OTHERS_READ);
                            if ((mode & 0002) != 0) perms.add(PosixFilePermission.OTHERS_WRITE);
                            if ((mode & 0001) != 0) perms.add(PosixFilePermission.OTHERS_EXECUTE);
                            Files.setPosixFilePermissions(p, perms);
                        } catch (UnsupportedOperationException | SecurityException ignored) {}
                    }
                    outRes[0] = Value.fromInt(1);
                } catch (Exception e) {
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }
            case 28 -> { // M_REMOVE_DIRECTORY: path
                String pathStr = arg.toUtf8String();
                try {
                    Path p = vm.resolvePath(pathStr);
                    if (Files.isDirectory(p)) {
                        try {
                            Files.delete(p);
                            outRes[0] = Value.fromInt(1);
                            return;
                        } catch (java.nio.file.AccessDeniedException e) {
                            try {
                                p.toFile().setWritable(true);
                                Files.delete(p);
                                outRes[0] = Value.fromInt(1);
                                return;
                            } catch (Exception ignored) {}
                        }
                    }
                } catch (Exception ignored) {}
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 29 -> { // M_DELETE_FILE: path
                String pathStr = arg.toUtf8String();
                try {
                    Path p = vm.resolvePath(pathStr);
                    try {
                        boolean deleted = Files.deleteIfExists(p);
                        outRes[0] = Value.fromInt(deleted ? 1 : 0);
                        return;
                    } catch (java.nio.file.AccessDeniedException e) {
                        try {
                            p.toFile().setWritable(true);
                            boolean deleted = Files.deleteIfExists(p);
                            outRes[0] = Value.fromInt(deleted ? 1 : 0);
                            return;
                        } catch (Exception ignored) {}
                    }
                } catch (Exception ignored) {}
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 30 -> { // M_MOVE_FILE: {src, dst} or {src, dst, overwrite}
                if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    String src = arg.asSeq().get(0).toUtf8String();
                    String dst = arg.asSeq().get(1).toUtf8String();
                    boolean overwrite = arg.asSeq().size() > 2 && arg.asSeq().get(2).toIntCoerce() != 0;
                    try {
                        Path srcP = vm.resolvePath(src);
                        Path dstP = vm.resolvePath(dst);
                        if (!Files.exists(srcP)) {
                            outRes[0] = Value.fromInt(0);
                            return;
                        }
                        if (Files.exists(dstP) && !overwrite) {
                            outRes[0] = Value.fromInt(0);
                            return;
                        }
                        if (overwrite) {
                            Files.move(srcP, dstP, StandardCopyOption.REPLACE_EXISTING);
                        } else {
                            Files.move(srcP, dstP);
                        }
                        outRes[0] = Value.fromInt(1);
                        return;
                    } catch (Exception e) {
                        outRes[0] = Value.fromInt(0);
                        return;
                    }
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 31 -> { // M_COPY_FILE: {src, dst} or {src, dst, overwrite}
                if (arg.isSeq() && arg.asSeq().size() >= 2) {
                    String src = arg.asSeq().get(0).toUtf8String();
                    String dst = arg.asSeq().get(1).toUtf8String();
                    boolean overwrite = arg.asSeq().size() > 2 && arg.asSeq().get(2).toIntCoerce() != 0;
                    try {
                        Path srcP = vm.resolvePath(src);
                        Path dstP = vm.resolvePath(dst);
                        if (!Files.exists(srcP) || Files.isDirectory(srcP)) {
                            outRes[0] = Value.fromInt(0);
                            return;
                        }
                        Path parent = dstP.getParent();
                        if (parent != null && Files.exists(parent) && !Files.isWritable(parent)) {
                            outRes[0] = Value.fromInt(0);
                            return;
                        }
                        if (Files.exists(dstP) && !overwrite) {
                            outRes[0] = Value.fromInt(0);
                            return;
                        }
                        if (overwrite) {
                            Files.copy(srcP, dstP, StandardCopyOption.REPLACE_EXISTING);
                        } else {
                            Files.copy(srcP, dstP);
                        }
                        outRes[0] = Value.fromInt(1);
                        return;
                    } catch (Exception e) {
                        outRes[0] = Value.fromInt(0);
                        return;
                    }
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 32 -> { // M_FILE_EXISTS: path
                String pathStr = arg.toUtf8String();
                outRes[0] = Value.fromInt(Files.exists(vm.resolvePath(pathStr)) ? 1 : 0);
                return;
            }
            case 34 -> { // M_DISK_SIZE: path -> {total_bytes, used_bytes, free_bytes}
                String pathStr = arg.toUtf8String();
                if (pathStr.isEmpty()) pathStr = ".";
                try {
                    Path p = vm.resolvePath(pathStr);
                    FileStore fs = Files.getFileStore(p);
                    long total = fs.getTotalSpace();
                    long free = fs.getUsableSpace();
                    long used = Math.max(0L, total - free);
                    Sequence s = new Sequence(3);
                    s.setElement(0, Value.fromInt(total));
                    s.setElement(1, Value.fromInt(used));
                    s.setElement(2, Value.fromInt(free));
                    outRes[0] = Value.fromSeq(s);
                } catch (Exception e) {
                    Sequence s = new Sequence(3);
                    s.setElement(0, Value.fromInt(0));
                    s.setElement(1, Value.fromInt(0));
                    s.setElement(2, Value.fromInt(0));
                    outRes[0] = Value.fromSeq(s);
                }
                return;
            }
            case 60 -> { // M_FLUSH
                long h = arg.toIntCoerce();
                if (h == 1) System.out.flush();
                else if (h == 2) System.err.flush();
                else {
                    RandomAccessFile raf = vm.getOpenFiles().get(h);
                    if (raf != null) {
                        try { raf.getFD().sync(); } catch (IOException ignored) {}
                    }
                }
                return;
            }
            case 61 -> { // M_LOCK_FILE: {fn, lock_type, byte_range}
                if (arg.isSeq() && arg.asSeq().length() >= 2) {
                    long fn = arg.asSeq().get(0).toIntCoerce();
                    long ltype = arg.asSeq().get(1).toIntCoerce();
                    RandomAccessFile raf = vm.getOpenFiles().get(fn);
                    if (raf != null) {
                        try {
                            boolean shared = (ltype == 1);
                            java.nio.channels.FileLock fl = raf.getChannel().tryLock(0L, Long.MAX_VALUE, shared);
                            if (fl != null) {
                                vm.getFileLocks().put(fn, fl);
                                outRes[0] = Value.fromInt(1);
                                return;
                            }
                        } catch (Exception ignored) {
                        }
                    }
                }
                outRes[0] = Value.fromInt(0);
                return;
            }
            case 62 -> { // M_UNLOCK_FILE: {fn, byte_range}
                long fn = -1;
                if (arg.isSeq() && arg.asSeq().length() >= 1) {
                    fn = arg.asSeq().get(0).toIntCoerce();
                } else if (arg.isAtom()) {
                    fn = arg.toIntCoerce();
                }
                if (fn >= 0) {
                    java.nio.channels.FileLock fl = vm.getFileLocks().remove(fn);
                    if (fl != null) {
                        try {
                            fl.release();
                        } catch (Exception ignored) {}
                    }
                }
                outRes[0] = Value.fromInt(1);
                return;
            }
            case 63 -> { // M_CHDIR
                Path p = vm.resolvePath(arg.toUtf8String());
                if (Files.isDirectory(p)) {
                    vm.setCurrentWorkingDir(p);
                    outRes[0] = Value.fromInt(1);
                } else {
                    outRes[0] = Value.fromInt(0);
                }
                return;
            }

            default -> {}
        }
    }

    private static Value makeDirEntry(Path p) {
        String name = p.getFileName() != null ? p.getFileName().toString() : p.toString();
        return makeDirEntryWithName(p, name);
    }

    private static Value makeDirEntryWithName(Path p, String name) {
        StringBuilder attrs = new StringBuilder();
        long size = 0;
        ZonedDateTime mtime = ZonedDateTime.of(1970, 1, 1, 0, 0, 0, 0, ZoneId.systemDefault());
        try {
            BasicFileAttributes bfa = Files.readAttributes(p, BasicFileAttributes.class);
            if (bfa.isDirectory()) attrs.append('d');
            if (!Files.isWritable(p)) attrs.append('r');
            size = bfa.size();
            mtime = bfa.lastModifiedTime().toInstant().atZone(ZoneId.systemDefault());
        } catch (IOException ignored) {}

        Sequence entry = new Sequence(11);
        entry.setElement(0, Value.fromString(name));
        entry.setElement(1, Value.fromString(attrs.toString()));
        entry.setElement(2, Value.fromInt(size));
        entry.setElement(3, Value.fromInt(mtime.getYear()));
        entry.setElement(4, Value.fromInt(mtime.getMonthValue()));
        entry.setElement(5, Value.fromInt(mtime.getDayOfMonth()));
        entry.setElement(6, Value.fromInt(mtime.getHour()));
        entry.setElement(7, Value.fromInt(mtime.getMinute()));
        entry.setElement(8, Value.fromInt(mtime.getSecond()));
        entry.setElement(9, Value.fromInt(0));
        entry.setElement(10, Value.fromInt(0));
        return Value.fromSeq(entry);
    }

}
