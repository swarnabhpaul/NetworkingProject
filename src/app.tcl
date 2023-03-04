#Step 1 initialize variables
#Step 2 - Create a Simulator object
#step 3 - Create Tracing and animation file
#step 4 - topography
#step 5 - GOD - General Operations Director
#step 6 - Create nodes
#Step 7 - Create Channel (Communication PATH)
#step 8 - Position of the nodes (Wireless nodes needs a location)
#step 9 - Any mobility codes (if the nodes are moving)
#step 10 - TCP, UDP Traffic
#run the simulation

#initialize the variables
set val(chan)           Channel/WirelessChannel    ;#Channel Type
set val(prop)           Propagation/TwoRayGround   ;# radio-propagation model
set val(netif)          Phy/WirelessPhy            ;# network interface type WAVELAN DSSS 2.4GHz
set val(mac)            Mac/802_11                 ;# MAC type
set val(ifq)            Queue/DropTail/PriQueue    ;# interface queue type
set val(ll)             LL                         ;# link layer type
set val(ant)            Antenna/OmniAntenna        ;# antenna model
set val(ifqlen)         50                         ;# max packet in ifq
set val(nn)             150                         ;# number of mobilenodes
set val(rp)             AODV                       ;# routing protocol
set val(x)  500   ;# in metres
set val(y)  500   ;# in metres
set val(stop)		10
set noOfChannels 3
set thresholdDataRate 9.0                          ;# value is in Mbps
set thresholdEnergy 2.0                            ;# value is in Joules
#Adhoc OnDemand Distance Vector

# Create a simulator object
set ns [new Simulator]

#creation of Trace and namfile
set tracefile [open aout.tr w]
$ns trace-all $tracefile

#Creation of Network Animation file
set namfile [open aout.nam w]
$ns namtrace-all-wireless $namfile $val(x) $val(y)

#create topography
set topo [new Topography]
$topo load_flatgrid $val(x) $val(y)

#GOD Creation - General Operations Director
create-god $val(nn)

set channel1 [new $val(chan)]
set channel2 [new $val(chan)]

#configure the node
$ns node-config -adhocRouting $val(rp) \
  -llType $val(ll) \
  -macType $val(mac) \
  -ifqType $val(ifq) \
  -ifqLen $val(ifqlen) \
  -antType $val(ant) \
  -propType $val(prop) \
  -phyType $val(netif) \
  -topoInstance $topo \
  -agentTrace ON \
  -macTrace ON \
  -routerTrace ON \
  -movementTrace ON \
  -channel $channel1

# Define different colors
# for data flows (for NAM)
#$ns color 1 Blue
#$ns color 2 Red

# Create BS
set node_(0) [$ns node]
set arrX(0) [ expr $val(x)/2 ]
set arrY(0) [ expr $val(y)/2 ]
$node_(0) set X_ $arrX(0)
$node_(0) set Y_ $arrY(0)
#$node_(0) random-motion 0
$ns initial_node_pos $node_(0) 10
$node_(0) color red
$ns at 0.0 "$node_(0) color red"

# Create nodes
set minDist 10
for { set i 1 } { $i <= $val(nn) } { incr i } {
  set node_($i) [$ns node]
}


# Read co-ordinate data of nodes from file and initialize them
set fx [open "Nodes_X_$val(nn).txt" "r"]
for {set i 1} {$i <= $val(nn)} {incr i} {
  fconfigure $fx -buffering line
  gets $fx data
  # Putting the data into an array
  set arrX($i) $data
}
set fx [open "Nodes_Y_$val(nn).txt" "r"]
for {set i 1} {$i <= $val(nn)} {incr i} {
  fconfigure $fx -buffering line
  gets $fx data
  # Putting the data into an array
  set arrY($i) $data
}
for {set i 1} {$i <= $val(nn)} {incr i} {
  $node_($i) set X_ $arrX($i)
  $node_($i) set Y_ $arrY($i)
  $node_($i) random-motion 0
  $ns initial_node_pos $node_($i) 10
}

# Function to calculate external interference caused by the same RB to the receiver
proc externalInterference { receiver currentClusterhead clusterheadsForRB_arg noOfClustersforRB_arg channel arrX_arg arrY_arg } {
  upvar 1 $clusterheadsForRB_arg clusterheadsForRB
  upvar 1 $noOfClustersforRB_arg noOfClustersforRB
  upvar 1 $arrX_arg arrX
  upvar 1 $arrY_arg arrY
  # Set constants
  set P 1.425
  set g_mul_h_0_sqr_mul_epsilon 0.0011015393
  set alpha 4
  # Calculate interference using formula
  set summation_l 0
  for { set i 0 } { $i < $noOfClustersforRB($channel) } { incr i } {
    if { $clusterheadsForRB($channel,$i) != $currentClusterhead } {
      set l [ expr ( $arrX($clusterheadsForRB($channel,$i)) - $arrX($receiver) ) * ( $arrX($clusterheadsForRB($channel,$i)) - $arrX($receiver) ) + ( $arrY($clusterheadsForRB($channel,$i)) - $arrY($receiver) ) * ( $arrY($clusterheadsForRB($channel,$i)) - $arrY($receiver) ) ]
      set l [ expr sqrt($l) ]
      set summation_l [ expr $summation_l + pow($l,[ expr -$alpha ]) ]
    }
  }
  set I [ expr $P * $g_mul_h_0_sqr_mul_epsilon * $summation_l ]
  return $I
}

# Function to find data rate to receiver
proc DATAtoreceiver { receiver currentClusterhead clusterheadsForRB_arg noOfClustersforRB_arg channel arrX_arg arrY_arg } {
  upvar 1 $clusterheadsForRB_arg clusterheadsForRB
  upvar 1 $noOfClustersforRB_arg noOfClustersforRB
  upvar 1 $arrX_arg arrX
  upvar 1 $arrY_arg arrY
  # Set constants
  set W 5
  set P 1.425
  set g_mul_h_0_sqr_mul_epsilon 0.0011015393
  set alpha 4
  set sigma_sqr 1.995262315e-14
  # Calculation of datarate
  set I [ externalInterference $receiver $currentClusterhead clusterheadsForRB noOfClustersforRB $channel arrX arrY ]
  set l [ expr ( $arrX($receiver) - $arrX($currentClusterhead) ) * ( $arrX($receiver) - $arrX($currentClusterhead) ) + ( $arrY($receiver) - $arrY($currentClusterhead) ) * ( $arrY($receiver) - $arrY($currentClusterhead) ) ]
  set l [ expr sqrt($l) ]
  set G [ expr $g_mul_h_0_sqr_mul_epsilon * pow($l,[ expr -$alpha ]) ]
  set gamma [ expr [ expr $P * $G ] / [ expr $sigma_sqr + $I ] ]
  set datarate [ expr $W * [ expr log([ expr 1 + $gamma ]) / log(2) ] ]
  return $datarate
}

# Function to perform bubble sort of arr with reference to values in arrVal in ascending order
proc sort { arr_arg arrVal_arg N } {
  upvar #0 $arr_arg arr
  upvar #0 $arrVal_arg arrVal
  set swap -1.0
  for { set i 0 } { $i < [ expr $N - 1 ]} { incr i } {
    for { set j [ expr $i + 1 ] } { $j < $N } { incr j } {
      if { $arrVal($i) > $arrVal($j) } {
        set swap $arr($i)
        set arr($i) $arr($j)
        set arr($j) $swap
        set swap $arrVal($i)
        set arrVal($i) $arrVal($j)
        set arrVal($j) $swap
      }
    }
  }
}

# Function to print an array
proc printArray { arr_arg N } {
  upvar 1 $arr_arg arr
  for { set i 0 } { $i < $N } { incr i } {
    puts -nonewline "$arr($i) "
  }
}

#Function to compute data rate from BS to cluster head
proc DATAtoCH { clusterHead BS arrX_arg arrY_arg } {
  upvar 1 $arrX_arg arrX
  upvar 1 $arrY_arg arrY
  # Set constants
  set W 5
  set P 39.810717055
  set g_mul_h_0_sqr_mul_epsilon 0.0011015393
  set alpha 4
  set sigma_sqr 1.995262315e-14
  # Calculation of datarate
  set l [ expr ( $arrX($clusterHead) - $arrX($BS) ) * ( $arrX($clusterHead) - $arrX($BS) ) + ( $arrY($clusterHead) - $arrY($BS) ) * ( $arrY($clusterHead) - $arrY($BS) ) ]
  set l [ expr sqrt($l) ]
  set G [ expr $g_mul_h_0_sqr_mul_epsilon * pow($l,[ expr -$alpha ]) ]
  set gamma [ expr [ expr $P * $G ] / [ expr $sigma_sqr ] ]
  set datarate [ expr $W * [ expr log([ expr 1 + $gamma ]) / log(2) ] ]
  return $datarate
}

# Function to compute the energy consumed by a cluster head
proc energyConsumedByCH { clusterHead BS worstLinkDR clusterSize arrX_arg arrY_arg } {
  upvar 1 $arrX_arg arrX
  upvar 1 $arrY_arg arrY
  set D_T 1
  set P_K_Rx 1.8
  set P_K_Tx 1.425
  set receivingEnergyBS [ expr $D_T * $P_K_Rx / [ DATAtoCH $clusterHead $BS arrX arrY ] ]
  if { $clusterSize == 1 } {
    set epsilon_k 1.0
  } else {
    set epsilon_k [ expr 1.0 / [ expr $clusterSize - 1 ] ]
  }
  set transmittingEnergyOfCH [ expr [ expr $D_T * $epsilon_k * $P_K_Tx * $clusterSize ] / $worstLinkDR ]
  set totalEnergyOfCH [ expr $receivingEnergyBS + $transmittingEnergyOfCH ]
  return $totalEnergyOfCH
}

# Initialize nodes randomly
# set i 1
# while { $i <= $val(nn) } {
#   set X [ expr rand() * [ expr $val(x) - 1 ] ]
#   set Y [ expr rand() * [ expr $val(y) - 1 ] ]
#   # comment the above 2 lines and also the file writing code
#   #  and take input for X and Y from text files:
#   # Naming convention: Nodes_<number of nodes>_X.txt
#   # Naming convention: Nodes_<number of nodes>_Y.txt










#   set minDistMaintained 1
#   for { set j 0 } { $j < $i } { incr j } {
#     if { [ expr ( $X - $arrX($j) ) * ( $X - $arrX($j) ) + ( $Y - $arrY($j) ) * ( $Y - $arrY($j) ) ] < [ expr $minDist * $minDist ] } {
#       set minDistMaintained 0
#       break
#     }
#   }
#   if { $minDistMaintained == 1 } {
#     set arrX($i) $X
#     set arrY($i) $Y
#     $node_($i) set X_ $X
#     $node_($i) set Y_ $Y
#     #$node_($i) random-motion 0
#     $ns initial_node_pos $node_($i) 10
#     incr i
#   }
# }

# Initialize flag (channel) for nodes
for { set i 1 } { $i <= $val(nn) } { incr i } {
  set flag($i) 0
}

# Allocate clusters
puts "START"
set noOfClusters 0
set clusterRadius 30
for { set i 1 } { $i <= $val(nn) } { incr i } {
  # Check whether current node can be cluster's central node
  if { $flag($i) != 0 } {
    continue
  }
  set clusterPossible 0
  set numNodesInCluster 0
  for {set j 1 } { $j <= $noOfChannels } { incr j } {
    set allocatedChannel($j) 0
  }
  for {set j 0 } { $j < $noOfClusters } { incr j } {
    if { [ expr ( $arrX($i) - $arrX($clusterCentralNode($j)) ) * ( $arrX($i) - $arrX($clusterCentralNode($j)) ) + ( $arrY($i) - $arrY($clusterCentralNode($j)) ) * ( $arrY($i) - $arrY($clusterCentralNode($j)) ) ] < [ expr $clusterRadius * $clusterRadius * 4 ] && $i != $clusterCentralNode($j) } {
      set allocatedChannel($flag($clusterCentralNode($j))) 1
    }
  }
  for {set j 1 } { $j <= $val(nn) } { incr j } {
    if { [ expr ( $arrX($i) - $arrX($j) ) * ( $arrX($i) - $arrX($j) ) + ( $arrY($i) - $arrY($j) ) * ( $arrY($i) - $arrY($j) ) ] < [ expr $clusterRadius * $clusterRadius ] && $i != $j && $flag($j) == 0 } {
      incr numNodesInCluster
    }
  }
  for {set j 1 } { $j <= $noOfChannels } { incr j } {
    if { $allocatedChannel($j) == 0 && $numNodesInCluster > 0 } {
      set clusterPossible $j
      break
    }
  }
  # Allocate cluster if possible
  if { $clusterPossible != 0 } {
    set clusterSize($noOfClusters) 0
    set clusterCentralNode($noOfClusters) $i
    set flag($i) $clusterPossible
    for {set j 1 } { $j <= $val(nn) } { incr j } {
      if { [ expr ( $arrX($i) - $arrX($j) ) * ( $arrX($i) - $arrX($j) ) + ( $arrY($i) - $arrY($j) ) * ( $arrY($i) - $arrY($j) ) ] < [ expr $clusterRadius * $clusterRadius ] && $i != $j && $flag($j) == 0 } {
        set clusterNodes($noOfClusters,$clusterSize($noOfClusters)) $j
        set flag($j) $clusterPossible
        incr clusterSize($noOfClusters)
      }
    }
    incr noOfClusters
  }
}

# Find clusterheads for each RB
for { set i 1 } { $i <= $noOfChannels } { incr i } {
  set noOfClustersforRB($i) 0
}
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set clusterheadsForRB($flag($clusterCentralNode($i)),$noOfClustersforRB($flag($clusterCentralNode($i)))) $clusterCentralNode($i)
  incr noOfClustersforRB($flag($clusterCentralNode($i)))
}

# Print the clusters and longest distance member of each cluster. Also find cluster number of each cluster node. Also find data rate for each cluster.
for { set i 1 } { $i <= $val(nn) } { incr i } {
  set parentCluster($i) -1
  set nodeClusterIndex($i) -1
}
set totalClusterNodes 0
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set longestDistMember($i) -1
  set longestDist($i) -1
  puts -nonewline "$clusterCentralNode($i) -> "
  for { set j 0 } { $j < $clusterSize($i) } { incr j } {
    puts -nonewline "$clusterNodes($i,$j) "
    set allClusterNodesList($totalClusterNodes) $clusterNodes($i,$j)
    set parentCluster($clusterNodes($i,$j)) $i
    set nodeClusterIndex($clusterNodes($i,$j)) $j
    incr totalClusterNodes
    if { $longestDistMember($i) == -1 || [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ] > $longestDist($i) } {
      set longestDistMember($i) $clusterNodes($i,$j)
      set longestDist($i) [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ]
    }
  }
  puts -nonewline "($longestDistMember($i) : $longestDist($i)) "
  set dataRateOfCluster($i) [ DATAtoreceiver $longestDistMember($i) $clusterCentralNode($i) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($i)) arrX arrY ]
  puts -nonewline "(Data rate: $dataRateOfCluster($i) Mbps) "
  puts -nonewline "(RB: $flag($clusterCentralNode($i)))"
  puts ""
}

# Color the nodes according to channel (1 - green & 2 - blue)
for { set i 0 } { $i < $noOfClusters } { incr i } {
  if { $flag($clusterCentralNode($i)) == 1} {
    $node_($clusterCentralNode($i)) color green
    $ns at 0.0 "$node_($clusterCentralNode($i)) color green"
  }
  if { $flag($clusterCentralNode($i)) == 2} {
    $node_($clusterCentralNode($i)) color blue
    $ns at 0.0 "$node_($clusterCentralNode($i)) color blue"
  }
  if { $flag($clusterCentralNode($i)) == 3} {
    $node_($clusterCentralNode($i)) color yellow
    $ns at 0.0 "$node_($clusterCentralNode($i)) color yellow"
  }
  for { set j 0 } { $j < $clusterSize($i) } { incr j } {
    if { $flag($clusterNodes($i,$j)) == 1 } {
      $node_($clusterNodes($i,$j)) color green
      $ns at 0.0 "$node_($clusterNodes($i,$j)) color green"
    }
    if { $flag($clusterNodes($i,$j)) == 2 } {
      $node_($clusterNodes($i,$j)) color blue
      $ns at 0.0 "$node_($clusterNodes($i,$j)) color blue"
    }
    if { $flag($clusterNodes($i,$j)) == 3 } {
      $node_($clusterNodes($i,$j)) color yellow
      $ns at 0.0 "$node_($clusterNodes($i,$j)) color yellow"
    }
  }
}

# Find number of nodes allocated to clusters
set servedUserCount 0
for { set i 1 } { $i <= $val(nn) } { incr i } {
  if { $flag($i) != 0 } {
    incr servedUserCount
  }
}
puts "Served users -> $servedUserCount out of $val(nn)"

# Store the x and y co-ordinates in different files
# arrX(0 to val(nn)) has x co-ordinates
# arrY(0 to val(nn)) has y co-ordinates
# Naming convention: Nodes_<number of nodes>_X.txt
# Naming convention: Nodes_<number of nodes>_Y.txt

# for { set i 1 } { $i <= $val(nn) } { incr i } {
#   set fx [open "Nodes_X_$val(nn).txt" a+]
#   puts $fx $arrX($i)
#   close $fx

#   set fy [open "Nodes_Y_$val(nn).txt" a+]
#   puts $fy $arrY($i)
#   close $fy
# }

# Select some nodes randomly for mobility
set noOfMobilityNodes $totalClusterNodes
set velocity 10
# puts ""
# puts "Mobility nodes: "
# for { set i 0 } { $i < $noOfMobilityNodes } { incr i } {
#   set index [ expr {int(rand()*$totalClusterNodes)} ]
#   set mobNode($i) $allClusterNodesList($index)
#   puts -nonewline "$mobNode($i) "
#   set coordinatesAllocated 0
#   while { $coordinatesAllocated == 0 } {
#     set X [ expr rand() * [ expr $val(x) - 1 ] ]
#     set Y [ expr rand() * [ expr $val(y) - 1 ] ]
#     set minDistMaintained 1
#     for { set j 0 } { $j <= $val(nn) } { incr j } {
#       if { $mobNode($i) != $j && [ expr ( $X - $arrX($j) ) * ( $X - $arrX($j) ) + ( $Y - $arrY($j) ) * ( $Y - $arrY($j) ) ] < [ expr $minDist * $minDist ] } {
#         set minDistMaintained 0
#         break
#       }
#     }
#     if { $minDistMaintained == 1 && [ expr ( $X - $arrX($mobNode($i)) ) * ( $X - $arrX($mobNode($i)) ) + ( $Y - $arrY($mobNode($i)) ) * ( $Y - $arrY($mobNode($i)) ) ] < [ expr $velocity * $velocity * 5 * 5 ] } {
#       set mobX($i) $X
#       set mobY($i) $Y
#       set arrX($mobNode($i)) $X
#       set arrY($mobNode($i)) $Y
#       set coordinatesAllocated 1
#     }
#   }
#   $ns at 2 "$node_($mobNode($i)) setdest $mobX($i) $mobY($i) $velocity "
#   for { set j $index } { $j < [ expr $totalClusterNodes - 1 ] } { incr j } {
#     set allClusterNodesList($j) $allClusterNodesList([ expr $j + 1 ])
#   }
#   incr totalClusterNodes -1
# }
# puts ""

# Read mobility nodes data from file
# Naming convention: Destination_<number of nodes>_X_<velocity>_<no of moblienodes>.txt
# Naming convention: Destination_<number of nodes>_Y_<velocity>_<no of moblienodes>.txt
set fx [open "destination_coordinates/Destination_$val(nn)_X_($velocity)_$noOfMobilityNodes.txt" r]
set fy [open "destination_coordinates/Destination_$val(nn)_Y_($velocity)_$noOfMobilityNodes.txt" r]
for { set i 0 } { $i < $noOfMobilityNodes } { incr i } {
  gets $fx data
  set mobNode($i) $data
  gets $fx data
  set mobX($i) $data
  set arrX($mobNode($i)) $data

  gets $fy data
  gets $fy data
  set mobY($i) $data
  set arrY($mobNode($i)) $data
  $ns at 2 "$node_($mobNode($i)) setdest $mobX($i) $mobY($i) $velocity "
}
close $fx
close $fy

# Store destination of mobility node in file
# Naming convention: Destination_<number of nodes>_X_<velocity>_<no of moblienodes>.txt
# Naming convention: Destination_<number of nodes>_Y_<velocity>_<no of moblienodes>.txt
# set fx [open "destination_coordinates/Destination_$val(nn)_X_($velocity)_$noOfMobilityNodes.txt" w]
# set fy [open "destination_coordinates/Destination_$val(nn)_Y_($velocity)_$noOfMobilityNodes.txt" w]
# for { set i 0 } { $i < $noOfMobilityNodes } { incr i } {
#   puts $fx $mobNode($i)
#   puts $fx $mobX($i)

#   puts $fy $mobNode($i)
#   puts $fy $mobY($i)
# }
# close $fx
# close $fy


#Delete empty/obsolete clusters
# set updatedNoOfClusters 0
# for { set i 0 } { $i < $noOfClusters } { incr i } {
#   if { $clusterSize($i) != 0 } {
#     for { set j 0 } { $j < $clusterSize($i) } { incr j } {
#       set clusterNodes($updatedNoOfClusters,$j) $clusterNodes($i,$j)
#     }
#     set clusterCentralNode($updatedNoOfClusters) $clusterCentralNode($i)
#     set clusterSize($updatedNoOfClusters) $clusterSize($i)
#     incr updatedNoOfClusters
#   }
# }
# set noOfClusters $updatedNoOfClusters

# Print the new clusters along with the max distance node (data rate)
puts ""
puts "New clusters:"
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set longestDistMember($i) -1
  set longestDist($i) -1
  puts -nonewline "$clusterCentralNode($i) -> "
  for { set j 0 } { $j < $clusterSize($i) } { incr j } {
    puts -nonewline "$clusterNodes($i,$j) "
    if { $longestDistMember($i) == -1 || [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ] > $longestDist($i) } {
      set longestDistMember($i) $clusterNodes($i,$j)
      set longestDist($i) [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ]
    }
  }
  puts -nonewline "($longestDistMember($i) : $longestDist($i)) "
  set dataRateOfCluster($i) [ DATAtoreceiver $longestDistMember($i) $clusterCentralNode($i) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($i)) arrX arrY ]
  puts -nonewline "(Data rate: $dataRateOfCluster($i) Mbps) "
  puts -nonewline "(RB: $flag($clusterCentralNode($i)))"
  puts ""
}

# Find receivers with data rate < threshold data rate. Check only the mobilenodes
puts ""
set noOfHandOffNodes 0
for { set i 0 } { $i < $noOfMobilityNodes } { incr i } {
  if { $parentCluster($mobNode($i)) != -1 } {
    set dataRate [ DATAtoreceiver $mobNode($i) $clusterCentralNode($parentCluster($mobNode($i))) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($parentCluster($mobNode($i)))) arrX arrY ]
    puts "Data Rate for $mobNode($i) is $dataRate"
    if { $dataRate < $thresholdDataRate } {
      set handOffNodes($noOfHandOffNodes) $mobNode($i)
      set handOffNodesDR($noOfHandOffNodes) $dataRate
      incr noOfHandOffNodes
    }
  }
}

# Sort the receivers wrt data rate
puts "\nBefore sorting wrt data rate: "
puts -nonewline "Nodes: "
printArray handOffNodes $noOfHandOffNodes
puts -nonewline "\nData rate: "
printArray handOffNodesDR $noOfHandOffNodes
sort handOffNodes handOffNodesDR $noOfHandOffNodes
puts "\nAfter sorting wrt data rate: "
puts -nonewline "Nodes: "
printArray handOffNodes $noOfHandOffNodes
puts -nonewline "\nData rate: "
printArray handOffNodesDR $noOfHandOffNodes
puts ""

# Find the nodes to be removed from the clusters one by one until energy consumed by that cluster head falls below threshold energy
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set noOfClusterNodesForHandOff($i) 0
}
for { set i 0 } { $i < $noOfHandOffNodes } { incr i } {
  set clusterNodesForHandOff($parentCluster($handOffNodes($i)),$noOfClusterNodesForHandOff($parentCluster($handOffNodes($i)))) $handOffNodes($i)
  incr noOfClusterNodesForHandOff($parentCluster($handOffNodes($i)))
}
# debug print
puts ""
puts "Hand Off nodes cluster wise:"
for { set i 0 } { $i < $noOfClusters } { incr i } {
  if { $noOfClusterNodesForHandOff($i) > 0 } {
    puts -nonewline "$clusterCentralNode($i) -> "
    for { set j 0 } { $j < $noOfClusterNodesForHandOff($i) } { incr j } {
      puts -nonewline "$clusterNodesForHandOff($i,$j) "
    }
    puts ""
  }
}

# Start removing hand-off nodes from each cluster until consumed energy of that cluster head < threshold energy
set totalRequiredHandoff 0
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set indexOfCluster($i) $i
  set noOfNodesRemovedFromCluster($i) 0
  if { $noOfClusterNodesForHandOff($i) > 0 } {
    set CHenergyConsumed [ energyConsumedByCH $clusterCentralNode($i) 0 $dataRateOfCluster($i) $clusterSize($i) arrX arrY ]
    puts "(Initial: $CHenergyConsumed) "
    for { set j 0 } { $j < $noOfClusterNodesForHandOff($i) && $CHenergyConsumed > $thresholdEnergy } { incr j } {
      for { set k $nodeClusterIndex($clusterNodesForHandOff($i,$j)) } { $k < [ expr $clusterSize($i) - 1 ] } { incr k } {
        set clusterNodes($i,$k) $clusterNodes($i,[ expr $k + 1 ])
        incr nodeClusterIndex($clusterNodes($i,[ expr $k + 1 ])) -1
      }
      set nodeClusterIndex($clusterNodesForHandOff($i,$j)) -1
      set flag($clusterNodesForHandOff($i,$j)) 0
      $node_($clusterNodesForHandOff($i,$j)) color black
      $ns at 7.0 "$node_($clusterNodesForHandOff($i,$j)) color black"
      incr clusterSize($i) -1
      puts -nonewline "Removed $clusterNodesForHandOff($i,$j) ( cluster energy $CHenergyConsumed -> "
      if { $clusterSize($i) > 0 } {
        # Recompute worst link data rate of cluster
        set longestDistMember($i) -1
        for { set k 0 } { $k < $clusterSize($i) } { incr k } {
          if { $longestDistMember($i) == -1 || [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$k)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$k)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$k)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$k)) ) ] > $longestDist($i) } {
            set longestDistMember($i) $clusterNodes($i,$k)
            set longestDist($i) [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$k)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$k)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$k)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$k)) ) ]
          }
        }
        set dataRateOfCluster($i) [ DATAtoreceiver $longestDistMember($i) $clusterCentralNode($i) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($i)) arrX arrY ]
        set CHenergyConsumed [ energyConsumedByCH $clusterCentralNode($i) 0 $dataRateOfCluster($i) $clusterSize($i) arrX arrY ]
      }
      puts "$CHenergyConsumed)"
      incr noOfNodesRemovedFromCluster($i)
      incr totalRequiredHandoff
    }
  }
}
puts "\nNo of required hand-off: $totalRequiredHandoff\n"

# Sort the clusters wrt no. of nodes removed
puts "\nBefore sorting wrt no. of nodes removed: "
puts -nonewline "Clusters: "
printArray indexOfCluster $noOfClusters
puts -nonewline "\nNodes removed: "
printArray noOfNodesRemovedFromCluster $noOfClusters
sort indexOfCluster noOfNodesRemovedFromCluster $noOfClusters
puts "\nAfter sorting wrt no. of nodes removed: "
puts -nonewline "Clusters: "
printArray indexOfCluster $noOfClusters
puts -nonewline "\nNodes removed: "
printArray noOfNodesRemovedFromCluster $noOfClusters
puts ""

# Try to assign clusters to hand off nodes
puts ""
puts "Hand offs:"
set noOfUserDropped 0
set HONodesTotalDR 0.0
for { set i [ expr $noOfClusters - 1 ] } { $i >= 0 } { incr i -1 } {
  if { $noOfNodesRemovedFromCluster($i) > 0 } {
    for { set j 0 } { $j < $noOfNodesRemovedFromCluster($i) } { incr j } {
      set minEnergy -1
      set possibleClusterIndex -1
      for { set k 0 } { $k < $noOfClusters } { incr k } {
        set dataRate [ DATAtoreceiver $clusterNodesForHandOff($indexOfCluster($i),$j) $clusterCentralNode($k) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($k)) arrX arrY ]
        if { $dataRate < $thresholdDataRate } {
          continue
        }
        if { $clusterSize($k) > 0 && [ expr ( $arrX($clusterNodesForHandOff($indexOfCluster($i),$j)) - $arrX($clusterCentralNode($k)) ) * ( $arrX($clusterNodesForHandOff($indexOfCluster($i),$j)) - $arrX($clusterCentralNode($k)) ) + ( $arrY($clusterNodesForHandOff($indexOfCluster($i),$j)) - $arrY($clusterCentralNode($k)) ) * ( $arrY($clusterNodesForHandOff($indexOfCluster($i),$j)) - $arrY($clusterCentralNode($k)) ) ] < $longestDist($k) } {
          set dataRate $dataRateOfCluster($k)
        }
        set CHenergyConsumed [ energyConsumedByCH $clusterCentralNode($k) 0 $dataRate [ expr $clusterSize($k) + 1 ] arrX arrY ]
        if { $CHenergyConsumed > $thresholdEnergy } {
          continue
        }
        if { $minEnergy == -1 || $CHenergyConsumed < $minEnergy } {
          set minEnergy $CHenergyConsumed
          set possibleClusterIndex $k
        }
      }
      if { $possibleClusterIndex != -1 } {
        set clusterNodes($possibleClusterIndex,$clusterSize($possibleClusterIndex)) $clusterNodesForHandOff($indexOfCluster($i),$j)
        incr clusterSize($possibleClusterIndex)
        set flag($clusterNodesForHandOff($indexOfCluster($i),$j)) $flag($clusterCentralNode($possibleClusterIndex))
        puts "$clusterNodesForHandOff($indexOfCluster($i),$j) -> $clusterCentralNode($possibleClusterIndex)"
        if { $flag($clusterNodesForHandOff($indexOfCluster($i),$j)) == 1 } {
          $node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color green
          $ns at 8.0 "$node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color green"
        }
        if { $flag($clusterNodesForHandOff($indexOfCluster($i),$j)) == 2 } {
          $node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color blue
          $ns at 8.0 "$node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color blue"
        }
        if { $flag($clusterNodesForHandOff($indexOfCluster($i),$j)) == 3 } {
          $node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color yellow
          $ns at 8.0 "$node_($clusterNodesForHandOff($indexOfCluster($i),$j)) color yellow"
        }
        set dataRateofHONode [ DATAtoreceiver $clusterNodesForHandOff($indexOfCluster($i),$j) $clusterCentralNode($possibleClusterIndex) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($possibleClusterIndex)) arrX arrY ]
        set HONodesTotalDR [ expr $HONodesTotalDR + $dataRateofHONode ]
      } else {
        puts "$clusterNodesForHandOff($indexOfCluster($i),$j) -> -1"
        incr noOfUserDropped
      }
    }
  }
}

# Print all the clusters after hand offs
set totalNetworkDR 0.0
puts "\nClusters after hand off:"
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set longestDistMember($i) -1
  set longestDist($i) -1
  puts -nonewline "$clusterCentralNode($i) -> "
  for { set j 0 } { $j < $clusterSize($i) } { incr j } {
    puts -nonewline "$clusterNodes($i,$j) "
    if { $longestDistMember($i) == -1 || [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ] > $longestDist($i) } {
      set longestDistMember($i) $clusterNodes($i,$j)
      set longestDist($i) [ expr ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) * ( $arrX($clusterCentralNode($i)) - $arrX($clusterNodes($i,$j)) ) + ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) * ( $arrY($clusterCentralNode($i)) - $arrY($clusterNodes($i,$j)) ) ]
    }
  }
  if { $clusterSize($i) > 0 } {
    puts -nonewline "($longestDistMember($i) : $longestDist($i)) "
    set dataRateOfCluster($i) [ DATAtoreceiver $longestDistMember($i) $clusterCentralNode($i) clusterheadsForRB noOfClustersforRB $flag($clusterCentralNode($i)) arrX arrY ]
    puts -nonewline "(Data rate: $dataRateOfCluster($i) Mbps) "
  }
  puts -nonewline "(RB: $flag($clusterCentralNode($i)))"
  puts ""
  set totalNetworkDR [ expr $totalNetworkDR + $dataRateOfCluster($i) * $clusterSize($i) ]
}
puts "\nNo. of user drop: $noOfUserDropped"
puts "\nNo. of cluster heads: $noOfClusters\n"

# Find number of nodes allocated to clusters
set servedUserCount 0
for { set i 1 } { $i <= $val(nn) } { incr i } {
  if { $flag($i) != 0 } {
    incr servedUserCount
  }
}
puts "Served users -> $servedUserCount out of $val(nn)"

# Find the total energy consumed
set totalEnergyConsumed 0.0
for { set i 0 } { $i < $noOfClusters } { incr i } {
  set CHenergyConsumed [ energyConsumedByCH $clusterCentralNode($i) 0 $dataRateOfCluster($i) $clusterSize($i) arrX arrY ]
  set totalEnergyConsumed [ expr $totalEnergyConsumed + $CHenergyConsumed ]
}
puts "\nTotal energy consumed: $totalEnergyConsumed"

puts "\nServed HO users -> [ expr $totalRequiredHandoff - $noOfUserDropped ] out of $val(nn)"

puts "\nTotal throughput (data rate): $totalNetworkDR"

puts "\nThroughput of HO users after HO (data rate): $HONodesTotalDR"

# Define a 'finish' procedure
proc finish {} {
  global ns tracefile namfile
  $ns flush-trace

  # Close the NAM trace file
  close $tracefile
  close $namfile

  # Execute NAM on the trace file
  exec nam aout.nam &
  exit 0
}

# Call the finish procedure after
# 10 seconds of simulation time
$ns at $val(stop) "$ns nam-end-wireless $val(stop)"
$ns at $val(stop) "finish"

# Run the simulation
$ns run




