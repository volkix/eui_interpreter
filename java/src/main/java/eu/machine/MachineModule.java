package eu.machine;

import eu.VM;
import eu.Value;

/**
 * Modular extension point for Euphorix {@code machine_func} / {@code machine_proc} IDs.
 *
 * <p>Each module owns its domain-specific runtime state (e.g. open HTTP servers, database
 * connections, sockets, compiled regexes, channels). Forked worker VMs and Virtual Threads
 * share the same registered module instances via the VM's dispatch table.</p>
 */
public interface MachineModule {

    /**
     * Returns all {@code machine_func}/{@code machine_proc} IDs handled by this module.
     */
    int[] handledIds();

    /**
     * Executes the given machine function ID directly on VM values.
     *
     * @param funcId     The numeric machine ID
     * @param arg        The Euphorix argument value
     * @param vm         The invoking VM instance (for path resolution, routine callbacks, or forking)
     * @param destAbsReg Destination absolute register (used by fork-style operations)
     * @return The resulting Euphorix {@link Value}
     */
    Value execute(int funcId, Value arg, VM vm, int destAbsReg);
}
