#!/bin/bash
#
#-------------------------------------------------------
#AUTHER:                yangshenghai                
#QQ MAIL:               3456859898@qq.com           
#DATA:                  forever                  
#FILENAME:              installk8s.sh       
#URL:                   http://www.***.com       
#DESCRIPTION:           install           
#COPYRIGHT:             2024 All right reserved     
#-------------------------------------------------------

IP=10.0.0.
MASTER=()
NODE=()

MASTER_NUM=1
MASTER_START=131
#master=10.0.0.
#master2=10.0.0.132
#master3=10.0.0.133

WORK_NUM=3
WORK_START=132
#node=10.0.0.
#node2=10.0.0.135
#node3=10.0.0.136

PROXY_NUM=0
PROXY_START=137
#proxy=10.0.0.
#proxy2=10.0.0.138

end1=$(( MASTER_START + MASTER_NUM - 1 ))
end2=$(( WORK_START + WORK_NUM - 1 ))
end3=$(( PROXY_START + PROXY_NUM - 1 ))

SUM=$(( $MASTER_NUM + $WORK_NUM + $PROXY_NUM ))

USER=root
PASSWORD=123

#specifically use for ubuntu24.04

pause() {
    echo "即将开始..."
    sleep 1
}

init(){
    echo "即将开始初始化本机环境
    注意： 本次初始化包括以下2点
    ** /etc/hosts环境创建
    ** ansible软件、环境部署
    "
    sleep 1

    echo "开始部署ansible"
    sleep 1
    apt update > /dev/null 2>&1         # 如果写成 2>&1 & 那就是直接后台执行，不管结束没有都直接吓一条
    apt install -y ansible chrony lrzsz
    mkdir -p /etc/ansible
    echo "hosts部署完成"
    sleep 2

    echo "开始设置hosts"
    # echo "****** 控制节点： *******"
    count=1
    echo '[master]' > /etc/ansible/hosts
    for i in $(seq $MASTER_START $end1); do
        echo "$IP$i node_ip=$IP$i" >> /etc/ansible/hosts
        eval MASTER${count}=$IP$i
        echo "$IP$i k8s-master0${count}.magedu.org" >> /etc/hosts
        count=$(( count+1 ))
    done
    echo '' >> /etc/ansible/hosts

    # echo "****** 工作节点： *******"
    count=1
    echo '[worker]' >> /etc/ansible/hosts
    for i in $(seq $WORK_START $end2); do
        echo "$IP$i node_ip=$IP$i" >> /etc/ansible/hosts
        eval WORKER${count}=$IP$i
        echo "$IP$i k8s-worker0${count}.megedu.org" >> /etc/hosts
        count=$(( count+1 ))
    done

    echo ' ' >> /etc/ansible/hosts
    echo '[master_init]' >> /etc/ansible/hosts
    echo "${IP}${MASTER_START}" >> /etc/ansible/hosts

    if $MASTER_NUM -lt 1 ;then
        echo "单主机模式--跳过···"
        sleep 1
    else
        count=1
        echo ' ' >> /etc/ansible/hosts
        echo '[master_add]' >> /etc/ansible/hosts
        for i in $(seq $MASTER_START $end1); do
            if $count -lt 1 ;then
                echo "" >> /etc/ansible/hosts
            else
                echo "$IP$i node_ip=$IP$i" >> /etc/ansible/hosts
            fi
            count=$(( count+1 ))
        done
    fi
}

ssh_verify(){
    sudo apt install sshpass -y
    KEY_FILE="$HOME/.ssh/id_rsa"
    if [ ! -f "$HOME/.ssh/id_rsa" ]; then
        echo "生成 SSH 密钥对..."
        ssh-keygen -t rsa -b 4096 -N "" -f "$KEY_FILE" >/dev/null
    else
        echo "SSH 密钥对已经存在，跳过生成步骤..."
    fi
    
    #master节点
    for (( i=1; i<=MASTER_NUM; i++ )); do
        sshpass -p "$PASSWORD" ssh-copy-id -o StrictHostKeyChecking=no -i "$KEY_FILE.pub" ${MASTER[$i]} > /dev/null
        # 检查复制是否成功
        if [ $? -eq 0 ]; then
            echo "公钥成功复制到 ${MASTER[$i]}！"
        else
            echo "公钥复制到 ${MASTER[$i]} 失败！"
        fi
    done
    #node节点
    for (( i=1; i<=WORK_NUM; i++ )); do
        sshpass -p "$PASSWORD" ssh-copy-id -o StrictHostKeyChecking=no -i "$KEY_FILE.pub" ${NODE[$i]} > /dev/null
        # 检查复制是否成功
        if [ $? -eq 0 ]; then
            echo "公钥成功复制到 ${NODE[$i]}！"
        else
            echo "公钥复制到 ${NODE[$i]} 失败！"
        fi
    done
    echo "即将返回首页..."
    sleep 3
}

init_cluster(){
    echo "即将开始..."
    sleep 2
    #defining array
    MASTER=()
    WORKER=()
    CAL=$MASTER_START
    for((i=1;i<=MASTER_NUM;i++));do
        MASTER[$i]="k8s-master$i.magedu.org"
        echo "${MASTER[$i]}"
        ansible $IP$CAL -m command -a "hostnamectl hostname k8s-master0$i.magedu.org" -b
        CAL=$(($CAL+1))
    done
    CAL=$WORK_START
    for((i=1;i<=WORK_NUM;i++));do
        WORKER[$i]="k8s-node$i.magedu.org"
        echo "${WORKER[$i]}"
        ansible $IP$CAL -m command -a "hostnamectl hostname k8s-node0$i.magedu.org" -b
        CAL=$(($CAL+1))
    done
    # ansible-playbook ./install_files/kubernetes/ansibel-install-file/initfiles/init_system.yaml
    ansible-playbook init_system.yaml
    echo "初始化完毕"
    sleep 2
    ansible all -m command -a "hostname" -b
}

install_K8s_cluster() {
    ansibel-playbook ./install_files/kubernetes/ansibel-install-file/
    echo "请问需要安装什么版本的容器运行时(建议Containerd)
    【1】Contaierd
    【2】Dcoker.io
    【3】EXIT"
    read version
    case $begin in
    1)
        # install_containerd 
        ansibel-playbook ./install_files/kubernetes/ansibel-install-file/ ;;
    2)
        #install_docker_cri 
        ansibel-playbook ./install_files/kubernetes/ansibel-install-file/ ;;
    3)
        exit ;; 
    *)
        echo "输入错误，重新输入正确数字"
    esac
}


#initialize all masters and workers nodes 
home_page(){
    while true ;do
        echo "********您正在使用的是k8s安装工具********
        请选择要进行的操作:
        【1】初始化本机环境
        【2】ssh免密认证
        【3】初始化集群
        【4】集群部署
        【5】***
        【6】exit
        ***没有ssh认证将寸步难行，请务必先ssh认证***
        "
        echo -n "输入你的操作："
        read begin
        case $begin in
        1)
            init ;;
        2)
            ssh_verify ;;
        3)
            init_cluster ;;
        4)
            install_K8s_cluster ;;
        5)
            echo "5空"
            sleep 3 ;;
        6)
            exit ;; 
        *)
            echo "输入错误，重新输入正确数字"
        esac
        # install kubernetes and add other nodes
        #ansible-playbook ./prometheus/ansibel-install-file/
    done
}


main() {
    echo "You are going to install Kubernetes"
    echo "安装前请确定你的集群环境"

    count=1
    echo "****** 控制节点： *******"
    for i in $(seq $MASTER_START $end1); do
        MASTER[$count]="$IP$i"
        echo "master${count}=${MASTER[$count]}"
        count=$(( count+1 ))
    done


    # Display the host of the worker node
    count=1
    echo "****** 工作节点： *******"
    for i in $(seq $WORK_START $end2); do
        NODE[$count]="$IP$i"
        echo "worker${count}=${NODE[$count]}"
        count=$(( count+1 ))
    done

    # # Display the host of the proxy node
    # count=1
    # echo "****** 代理节点： *******"
    # if [ $PROXY_NUM -eq 0 ]; then
    #     echo " "
    # else
    #     for i in $(seq $PROXY_START $end3); do
    #         echo "proxy${count}=${NODE[$count]}"
    #         count=$(( count+1 ))
    #     done
    # fi

    
    echo "****** 当前主机：$hostname *******"
    echo "确定目标主机是否无误"
    echo "[1] 确定   [2] 有误（退出重新修改）" 
    read getanswer
    case $getanswer in
    1)
        home_page ;;
    2)
        exit ;;
    *)
        echo "输入错误，重新输入【1】或【2】"
    esac
}

main