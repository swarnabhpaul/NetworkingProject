# Networking Project
B.Tech final year project

# Project Setup and Execution Guide

## Requirements

- **Operating System**: Windows 10  
- **WSL**: Ubuntu 20.04.4 LTS  
- **Xming**  
- **Visual Studio Code**  

---

## Setup

1. **Set up WSL for Windows 10**  
   [Refer Here](https://www.youtube.com/watch?v=5RTSlby-l9w)

2. **Install the required Ubuntu version** from the Microsoft Store.

3. **Download and install Xming**.

4. **Turn on Developer Mode**.

5. **Open Ubuntu terminal** and run the following commands:

   ```bash
   sudo apt update
   sudo apt-get install ns2
   sudo apt-get install nam
   sudo apt-get install gedit
   sudo apt install tcl
   ```

6. **Change directory in Ubuntu** to where your Windows files are located:

   ```bash
   cd /mnt/<Drive_letter>/path/to/your/files
   ```

   Example:
   ```bash
   cd /mnt/c/Users/pavan/Desktop
   ```

7. **Open XLaunch application** for server configuration:
   - First screen → Select **Full Screen**  
   - Second screen → Select **Start no client**  
   - Rest of the screens → Click **Next** and **Finish**  

   [Refer Here](https://www.youtube.com/watch?v=D3A2ZNZIQ1Q)

---

## Directory Structure

```
root/
│── src/
│   ├── app.tcl
│   └── app-clone.tcl
│── assets/
    └── tables_and_readings/
```

- `app.tcl` → Source code  
- `app-clone.tcl` → Clone program for comparative analysis  
- `assets/` → Contains all tables and readings for the project  

---

## Running the TCL File

1. Open **Ubuntu terminal**  
2. Navigate to the directory containing the `.tcl` file  
3. Run **Xming application**  
4. Set display variable and execute the TCL file:

   ```bash
   export DISPLAY=0:0
   ns filename.tcl
   ```

> The output is displayed in the terminal and the NS2 simulator window opens.

---

## Output Structure (`app.tcl`)

1. Initial clusters are displayed:  
   ```
   <cluster_head> → <clusters_members_list> (<longest_distance_member>: <squared_euclidean_distance>) 
   (Data rate: <worst_link_data_rate>) (RB: <resource_block>)
   ```

2. Number of served users  
3. New clusters after mobility  
4. Data rates for all mobile nodes  
5. Nodes and data rates before & after sorting (only those with data rate < threshold)  
6. Nodes requiring hand-off per cluster:  
   ```
   <cluster_head> → <list_of_nodes_that_require_handoff>
   ```
7. Change in cluster energy after removing nodes  
8. Number of nodes requiring hand-off  
9. Cluster indices & nodes to be removed (before & after sorting)  
10. Hand-offs in the format:  
    ```
    <node_requiring_handoff> → <new_cluster_head_for_the_node>
    ```
    `(-1 indicates node becomes unserved)`  
11. Final clusters after hand-offs  
12. Users dropped  
13. Total cluster heads  
14. Served users after hand-off  
15. Total consumed energy  
16. Served users among those requiring hand-off  
17. Total throughput of network  
18. Throughput of nodes that required hand-offs  

---

## Control Parameters (`app.tcl`)

The following variables can be modified to change behavior:

- `val(nn)` → Number of mobile nodes  
- `noOfChannels` → Number of resource blocks  
- `thresholdDataRate` → Threshold data rate (Mbps)  
- `thresholdEnergy` → Threshold energy (Joules)  
- `velocity` → Node velocity (m/s)  

---

## Output Structure (`app-clone.tcl`)

1. Initial clusters displayed  
2. Number of served users  
3. New clusters after mobility  
4. Data rates for all mobile nodes  
5. Nodes and data rates before & after sorting (only those with data rate < threshold)  
6. Nodes requiring hand-off per cluster  
7. Nodes removed from each cluster  
8. Number of nodes requiring hand-off  
9. Cluster indices & nodes to be removed (before & after sorting)  
10. Hand-offs in format:  
    ```
    <node_requiring_handoff> → <new_cluster_head_for_the_node>
    ```
    `(-1 indicates node becomes unserved)`  
11. Final clusters after hand-offs  
12. Users dropped  
13. Total cluster heads  
14. Served users after hand-off  
15. Total consumed energy  
16. Served users among those requiring hand-off  

---

## Control Parameters (`app-clone.tcl`)

The following variables can be modified to change behavior:

- `val(nn)` → Number of mobile nodes  
- `noOfChannels` → Number of resource blocks  
- `thresholdDataRate` → Threshold data rate (Mbps)  
- `velocity` → Node velocity (m/s)  
